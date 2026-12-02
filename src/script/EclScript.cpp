// Running the enemy scripts from assets/ecl/ instead of from the binary.
//
// The scripts are a transcription of the binary: one call per instruction, Lua's own `goto` for a
// jump, a label named after the offset a jump targets. The script decides nothing -- it asks the
// game how a comparison came out and branches on the answer, and it waits where the binary waits.
//
// The one thing that had to be got right, and was got wrong the first time: a C function that yields
// with plain `lua_yield` does not run again when the coroutine is resumed. The resume returns *from*
// the function, and the script carries on past the wait. `lua_yieldk` with a continuation is what
// makes a wait wait -- ANM has the same comment on its own `at`, for the same reason.

#include "script/EclScript.hpp"

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include <SDL3/SDL_stdinc.h>
extern "C"
{
#include <lua/lua.h>
#include <lua/lauxlib.h>
#include <lua/lualib.h>
}

#include "core/BackendLog.hpp"
#include "core/Log.hpp"
#include "data/AssetStore.hpp"
#include "game/EnemyManager.hpp"
#include "game/GameManager.hpp"
#include "script/EclManager.hpp"
#include "script/EclOpcodeNames.hpp"

namespace EclScript
{
namespace
{
lua_State *g_state = nullptr;
bool g_attempted = false;
bool g_available = false;

i32 g_selector = 0;
bool g_skipAll = false;
std::unordered_set<i32> g_skippedAnywhere;
std::unordered_set<i32> g_skippedInStage[9];

// Opcodes by name, built once.
std::unordered_map<std::string, i32> g_opcodes;

// The enemy the current Lua call belongs to. One script runs at a time.
Enemy *g_current = nullptr;

// Set while a script's own `SUB_CALL` is running.
//
// The call changes `ctx->subId` through `CallEclSub`, and `RunEcl` restarts a script whose subroutine
// has changed. Both are right; together they are not, because in a call the caller is suspended and
// has to stay.
bool g_insideCall = false;

// One running script.
struct Running
{
    int threadRef;
    i32 subId;

    // The periodic callback's own coroutine, when one is running. Zero means none.
    //
    // A callback is a call: while it runs the script is suspended, and the two are not advanced in
    // the same frame. Its instructions belong to its own subroutine, which is why the number is kept
    // beside it.
    int callbackRef = 0;
    i32 callbackSub = -1;

    // The callback's own clock, and the caller's while it is held.
    //
    // Only the clock moves: the rest of the context -- interpolators, animation slots, the per-frame
    // routine -- stays the enemy's, because those describe the enemy and not the subroutine.
    i32 callbackClock = 0;
    i32 callerClock = 0;

    // A copy of the instruction the enemy's per-frame routine reads its arguments from.
    //
    // `SET_EX_INS` stores a pointer to the instruction on the enemy, and the function it names is
    // called at the end of every frame after that. The interpreter's instruction is in the ecl file
    // and stays valid; a script's is a local, so without this copy the routine reads freed stack.
    std::vector<u8> exInstr;
};
std::unordered_map<Enemy *, Running> g_running;

// The stage tables, by stage number, and the host's loader.
std::unordered_map<i32, int> g_stages;
int g_hostRef = 0;

// Tracing, because a fault inside a script kills the process before the log is written.
void Trace(const char *format, ...)
{
    FILE *file = fopen("ecl_debug.txt", "a");
    if (!file)
    {
        return;
    }
    va_list args;
    va_start(args, format);
    vfprintf(file, format, args);
    va_end(args);
    fputc('\n', file);
    fclose(file);
}

void ReadEnvironment()
{
    // The scripts are the only way an enemy runs, so this no longer decides whether there are any.
    // The variable still names one stage's scripts, which is what a run that wants to watch a single
    // stage sets; without it every stage's scripts are used.
    const char *selector = SDL_getenv("TH07_ECL_LUA");
    g_selector = selector ? (i32)atoi(selector) : 1;
    if (g_selector == 0)
    {
        g_selector = 1;
    }

    const char *skip = SDL_getenv("TH07_ECL_LUA_SKIP");
    if (!skip)
    {
        return;
    }

    const char *cursor = skip;
    while (*cursor)
    {
        if (strncmp(cursor, "all", 3) == 0)
        {
            g_skipAll = true;
            cursor += 3;
        }
        else
        {
            i32 first = 0;
            i32 second = -1;
            i32 consumed = 0;
            if (sscanf(cursor, "%d:%d%n", &first, &second, &consumed) == 2)
            {
                if (first >= 1 && first <= 8 && second >= 0)
                {
                    g_skippedInStage[first].insert(second);
                }
                cursor += consumed;
            }
            else if (sscanf(cursor, "%d%n", &first, &consumed) == 1)
            {
                g_skippedAnywhere.insert(first);
                cursor += consumed;
            }
            else
            {
                cursor++;
            }
        }
        while (*cursor == ',' || *cursor == ' ')
        {
            cursor++;
        }
    }
}

void BuildOpcodeNames()
{
    for (i32 opcode = 0; opcode < EclOpcodeNames::ECL_OPCODE_COUNT; opcode++)
    {
        const char *name = EclOpcodeNames::kNames[opcode];
        if (name)
        {
            g_opcodes[name] = opcode;
        }
    }
    g_opcodes["OP0"] = 0;
}

int LoadAsset(const char *name)
{
    u32 size = 0;
    u8 *bytes = AssetStore::Read(name, &size);
    if (!bytes)
    {
        Log::Info("ecl: %s is missing", name);
        return 0;
    }

    int reference = 0;
    if (luaL_loadbuffer(g_state, (const char *)bytes, size, name) != LUA_OK ||
        lua_pcall(g_state, 0, 1, 0) != LUA_OK)
    {
        Log::Info("ecl: %s did not load: %s", name, lua_tostring(g_state, -1));
        lua_pop(g_state, 1);
    }
    else
    {
        reference = luaL_ref(g_state, LUA_REGISTRYINDEX);
    }
    free(bytes);
    return reference;
}

int StageTable(i32 stage)
{
    auto found = g_stages.find(stage);
    if (found != g_stages.end())
    {
        return found->second;
    }
    char name[64];
    snprintf(name, sizeof(name), "ecl/ecldata%d.lua", stage);
    const int reference = LoadAsset(name);
    g_stages[stage] = reference;
    return reference;
}

// The clock, read and written through the enemy's own timer.
int GetClock(lua_State *L)
{
    lua_pushinteger(L, g_current ? g_current->currentContext.time.current : 0);
    return 1;
}

int SetClock(lua_State *L)
{
    if (g_current)
    {
        g_current->currentContext.time.current = (i32)luaL_checkinteger(L, 1);
    }
    return 0;
}

// `at(t)`: waits until the enemy's clock has reached `t`.
//
// The continuation is the whole of it. With plain `lua_yield`, resuming returns from this function
// and the script carries on past the wait -- which is what made every earlier attempt run a whole
// subroutine inside one frame.
int AtContinue(lua_State *L, int status, lua_KContext context);

int At(lua_State *L)
{
    const i32 requested = (i32)luaL_checkinteger(L, 1);
    if (g_current && g_current->currentContext.time.current >= requested)
    {
        return 0;
    }
    Trace("yield sub=%d at=%d now=%d",
          (int)(g_current ? g_current->currentContext.subId : -1), (int)requested,
          (int)(g_current ? g_current->currentContext.time.current : -1));
    return lua_yieldk(L, 0, (lua_KContext)requested, AtContinue);
}

int AtContinue(lua_State *L, int status, lua_KContext context)
{
    (void)status;
    const i32 requested = (i32)context;
    if (g_current && g_current->currentContext.time.current < requested)
    {
        return lua_yieldk(L, 0, context, AtContinue);
    }
    return 0;
}

// Whether the last conditional jump was taken.
//
// The script asks the game what a comparison decided and then takes or does not take the `goto` the
// instruction guards. The answer is kept here rather than in the script so that it cannot drift from
// the instruction that produced it.
bool g_jumped = false;

// The subroutine whose instructions are running, innermost last, per enemy.
//
// A script's call nests, and during it the caller is suspended. The enemy's `subId` names the caller
// -- `RunEcl` compares it to decide whether the script it holds is still the enemy's, so a callee's
// number must not go there -- and this is what the log stamps an instruction with.
//
// Per enemy, because several run in the same frame and a call suspends across frames: one stack for
// the game let a boss's instruction be recorded under the name of whichever subroutine the scheduler
// happened to be inside.
std::unordered_map<Enemy *, std::vector<i32>> g_callStacks;

// The last comparison's answer, per enemy.
//
// A single flag would be right for a game that runs one script at a time. Several are active at once
// -- a boss, its midboss, the wave scheduler -- so one enemy's comparison was overwriting another's
// before it was read, and a script took a branch that belonged to a different enemy.
std::unordered_map<Enemy *, bool> g_jumpedByEnemy;

int TookJump(lua_State *L)
{
    // This enemy's answer, not the most recent one anybody gave.
    const bool held = g_current ? (g_jumpedByEnemy.count(g_current) && g_jumpedByEnemy[g_current])
                                : false;
    lua_pushboolean(L, held ? 1 : 0);
    return 1;
}

// One instruction, handed to the game.
int Instruction(lua_State *L)
{
    const char *name = luaL_checkstring(L, 1);
    auto found = g_opcodes.find(name);
    if (found == g_opcodes.end())
    {
        Log::Info("ecl: no instruction named %s", name);
        return 0;
    }

    const i32 opcode = found->second;
    // What is on the stack, in order: the name, the difficulty mask the script attached to it, the
    // object the method was taken from, then the arguments. `e:MOVE_DIR_TIME(60, 4, a, b)` reaches
    // here as ("MOVE_DIR_TIME", 255, e, 60, 4, a, b).
    const i32 mask = (i32)luaL_checkinteger(L, 2);
    const int count = lua_gettop(L) - 2;

    // Room for the head plus its arguments; the largest instruction takes thirteen.
    constexpr int MAX_ARGS = 16;
    u8 storage[sizeof(EclRawInstr) + MAX_ARGS * sizeof(AnyArg)];
    memset(storage, 0, sizeof(storage));
    EclRawInstr *instr = (EclRawInstr *)storage;
    instr->id = (i16)opcode;
    instr->time = (u32)(g_current ? g_current->currentContext.time.current : 0);
    // Which difficulties this instruction runs on, as a bit per difficulty.
    //
    // From the script, not a constant. The interpreter skips an instruction whose mask has no bit for
    // the difficulty being played, so a constant 255 runs the Lunatic-only instructions on Normal --
    // which looks like a script that fires far more bullets than it should, because it is doing
    // exactly that.
    instr->skipInstrOnDifficulty = (u8)mask;

    const int kept = count < MAX_ARGS ? count : MAX_ARGS;
    for (int index = 0; index < kept; index++)
    {
        const int position = index + 3;
        const int type = lua_type(L, position);
        if (type == LUA_TTABLE)
        {
            // A register reference, read or written. Either way the mask bit is set, because the
            // mask is what says the argument names a register rather than being a value; which of
            // the two it is, is the instruction's business and not the mask's.
            lua_getfield(L, position, "r");
            if (lua_isnil(L, -1))
            {
                lua_pop(L, 1);
                lua_getfield(L, position, "w");
            }
            instr->args[index].i = (i32)lua_tointeger(L, -1);
            lua_pop(L, 1);
            instr->paramMask |= (u16)(1 << index);
        }
        else if (type == LUA_TNUMBER && lua_isinteger(L, position))
        {
            instr->args[index].i = (i32)lua_tointeger(L, position);
        }
        else if (type == LUA_TNUMBER)
        {
            instr->args[index].f = (f32)lua_tonumber(L, position);
        }
        else
        {
            instr->args[index].i = 0;
        }
    }
    instr->size = (i16)(sizeof(EclRawInstr) + kept * sizeof(AnyArg));


    // Every instruction, with every argument, while TH07_ECL_TRACE is set.
    //
    // A script that runs correctly and leaves the screen wrong has to be told apart from a game that
    // performs an instruction differently from the one that was asked for. The two views of each
    // argument are both written because which one an instruction reads is a property of the
    // instruction, not of the script, and getting it wrong is invisible until it is looked at.
    // The instruction, in the form the interpreter writes it, so the two runs can be compared.
    const std::vector<i32> &stack = g_callStacks[g_current];
    const i32 runningSub = stack.empty() ? (i32)g_current->currentContext.subId : stack.back();
    // Named from the opcode, not from what the script called it: the interpreter names it from the
    // table, and an instruction that appears under two names reads as a difference where there is
    // none. Opcode zero has no name and both sides say `?`.
    BackendLog::Instruction(g_current, runningSub, instr, kept, EclOpcodeNames::Of(opcode));

    // The interpreter writes its line before it tests the difficulty, and a skipped instruction still
    // appears in its trace with the effect withheld. The same order here keeps the two sequences
    // comparable: an instruction one side mentions and the other does not reads as a difference
    // where there is none.
    if ((instr->skipInstrOnDifficulty & g_GameManager.difficultyMask) == 0)
    {
        return 0;
    }

    // A case that computes the cursor from the instruction's address can only do that when the
    // instruction is in the file; this one is on the stack, and the script owns the cursor.
    Enemy *const previous = g_current;
    EclManager::RunningFromScript = true;
    const ZunResult result = EclManager::ExecuteInstruction(g_current, instr);
    EclManager::RunningFromScript = false;

    // If that instruction installed a per-frame routine, the enemy now holds a pointer to the
    // instruction the routine reads its arguments from -- and this one is a local. Move it onto the
    // enemy's own copy before this function returns and the bytes go away. Checked after the
    // instruction runs, because that is when the pointer is set; the routine it names is then called
    // at the end of every frame for as long as the script leaves it installed.
    if (previous && previous->currentContext.eclExInstr == instr)
    {
        auto owner = g_running.find(previous);
        if (owner != g_running.end())
        {
            owner->second.exInstr.assign(storage, storage + instr->size);
            previous->currentContext.eclExInstr = (EclRawInstr *)owner->second.exInstr.data();
        }
    }

    g_current = previous;

    if (result == ZUN_ERROR)
    {
        lua_pushliteral(L, "the instruction ended the script");
        return lua_error(L);
    }

    // `SET_WAIT_TIMER` is a pause, and the interpreter takes it by ending the frame at the top of
    // its loop -- after consuming one of the wait's units and giving back the clock for it. There is
    // no loop here, so the script does the same and ends its turn: yielding is what ends a frame for
    // a script, and resuming continues after the instruction, which has already run.
    if (g_current && g_current->currentContext.waitTimer.GetCurrent() > 0)
    {
        g_current->currentContext.waitTimer--;
        g_current->currentContext.time.current--;
        return lua_yield(L, 0);
    }

    // A conditional decided something; remember what, so that `took_jump` can report it. `DEC_JUMP`
    // belongs here as much as the comparisons do: it is a conditional as far as the script is
    // concerned -- it counts down and then either jumps or does not -- and the jump is the `goto`
    // the script was written with.
    if ((opcode >= ECL_JUMP_IF_EQ && opcode <= ECL_JUMP_IF_GEQ_FLOAT) || opcode == ECL_DEC_JUMP)
    {
        g_jumpedByEnemy[g_current] = EclManager::LastComparisonHeld;
        g_jumped = EclManager::LastComparisonHeld;
    }
    return 0;
}

// The subroutine a call names, as a Lua function the caller can run directly.
// An instruction the script performs itself, recorded the way the interpreter records it.
//
// `SUB_CALL` and `SUB_RET` are the script's own control flow and never reach the game. They are still
// instructions in the file, and the interpreter writes a line for each; leaving them out of the
// script's log is a difference in the sequence that is not a difference in behaviour.
int Note(lua_State *L)
{
    const char *name = luaL_checkstring(L, 1);
    auto found = g_opcodes.find(name);
    if (found == g_opcodes.end() || !g_current)
    {
        return 0;
    }

    const int count = lua_gettop(L) - 1;
    constexpr int MAX_ARGS = 16;
    u8 storage[sizeof(EclRawInstr) + MAX_ARGS * sizeof(AnyArg)];
    memset(storage, 0, sizeof(storage));
    EclRawInstr *instr = (EclRawInstr *)storage;
    instr->id = (i16)found->second;
    instr->time = (u32)g_current->currentContext.time.current;

    const int kept = count < MAX_ARGS ? count : MAX_ARGS;
    for (int index = 0; index < kept; index++)
    {
        // The name is argument one, so the instruction's own arguments start at two.
        const int position = index + 2;
        if (lua_isinteger(L, position))
        {
            instr->args[index].i = (i32)lua_tointeger(L, position);
        }
    }

    const std::vector<i32> &stack = g_callStacks[g_current];
    const i32 runningSub = stack.empty() ? (i32)g_current->currentContext.subId : stack.back();
    BackendLog::Instruction(g_current, runningSub, instr, kept, name);
    return 0;
}

// The bits of the difficulties being played, as the interpreter has them.
//
// A script that performs an instruction itself -- a call with a difficulty mask -- has to make the
// test the interpreter would have made, and this is what it tests against.
int DifficultyMask(lua_State *L)
{
    lua_pushinteger(L, (lua_Integer)g_GameManager.difficultyMask);
    return 1;
}

int Subroutine(lua_State *L)
{
    const i32 subId = (i32)luaL_checkinteger(L, 1);
    const int table = StageTable(g_GameManager.currentStage);
    if (!table)
    {
        lua_pushnil(L);
        return 1;
    }
    // On `L`, not on the shared state. A C function called from a coroutine gets that coroutine's
    // stack: values pushed on the main state are invisible to it, and the single value it returns is
    // whatever happened to be on top of its own -- which is why the caller was handed a number where
    // it expected a function.
    lua_rawgeti(L, LUA_REGISTRYINDEX, table);
    lua_pushinteger(L, subId);
    lua_rawget(L, -2);
    lua_remove(L, -2);
    if (!lua_isfunction(L, -1))
    {
    }
    return 1;
}

// Entering a callee: a fresh context, the way `CallEclSub` makes one.
//
// The saved one goes on the enemy's own stack, so returning restores what the caller had without
// this side keeping a stack of its own: the caller's Lua frame is already suspended and holds
// everything else.
int EnterSub(lua_State *L)
{
    const i32 subId = (i32)luaL_checkinteger(L, 1);
    if (!g_current)
    {
        return 0;
    }
    if (!g_current->noStackRet && g_current->stackDepth < ENEMY_STACK_SIZE)
    {
        g_current->savedContextStack[g_current->stackDepth] = g_current->currentContext;
        g_current->stackDepth++;
    }
    // The clock and the cursor belong to the callee and are set for it; the enemy's identity does
    // not change. `CallEclSub` would also write `subId`, and that number is what `RunEcl` compares
    // against to decide whether the script it holds is still the enemy's -- a callee's number there
    // makes the caller look like some other script and the caller is thrown away.
    g_callStacks[g_current].push_back(subId);
    g_current->currentContext.curInstr = g_EclManager.subTable[subId];
    g_current->currentContext.time.current = 0;
    g_current->currentContext.waitTimer = 0;
    g_current->currentContext.eclContextArgs.globalVars = g_GlobalEclVars;

    // `CallEclSub` leaves the cursor at the callee's first instruction; a script has no cursor, and
    // the value it set points into the file, which is fine to keep but never read from here.
    return 0;
}

// Leaving a callee: put the caller's context back.
int LeaveSub(lua_State *L)
{
    (void)L;
    if (!g_current)
    {
        return 0;
    }
    if (g_current && !g_callStacks[g_current].empty())
    {
        g_callStacks[g_current].pop_back();
    }
    if (g_current->currentContext.isPeriodicSub)
    {
        g_current->savedEclContextArgs = g_current->currentContext.eclContextArgs;
        g_current->currentContext.isPeriodicSub = 0;
    }
    if (!g_current->noStackRet && g_current->stackDepth > 0)
    {
        g_current->stackDepth--;
        g_current->currentContext = g_current->savedContextStack[g_current->stackDepth];
    }
    return 0;
}

void Drop(Enemy *enemy)
{
    auto found = g_running.find(enemy);
    if (found == g_running.end())
    {
        return;
    }
    if (g_state && found->second.threadRef)
    {
        luaL_unref(g_state, LUA_REGISTRYINDEX, found->second.threadRef);
    }
    g_running.erase(found);
    g_jumpedByEnemy.erase(enemy);
    g_callStacks.erase(enemy);
}
} // namespace

bool Available()
{
    if (!g_attempted)
    {
        g_attempted = true;
        ReadEnvironment();
        {
            g_state = luaL_newstate();
            if (g_state)
            {
                luaL_openlibs(g_state);
                lua_register(g_state, "ecl_instruction", Instruction);
                lua_register(g_state, "ecl_clock", GetClock);
                lua_register(g_state, "ecl_set_clock", SetClock);
                lua_register(g_state, "ecl_at", At);
                lua_register(g_state, "ecl_took_jump", TookJump);
                lua_register(g_state, "ecl_note", Note);
                lua_register(g_state, "ecl_difficulty_mask", DifficultyMask);
                lua_register(g_state, "ecl_subroutine", Subroutine);
                lua_register(g_state, "ecl_enter_sub", EnterSub);
                lua_register(g_state, "ecl_leave_sub", LeaveSub);
                BuildOpcodeNames();
                g_hostRef = LoadAsset("ecl/host.lua");
                g_available = g_hostRef != 0;
                if (g_available)
                {
                    Log::Info("ecl: scripts from assets/ecl, selector %d\n", (int)g_selector);
                }
                else
                {
                    // There is no interpreter to fall back to: without this engine no enemy runs at
                    // all, and the stage reaches its closing dialogue with nothing having happened.
                    Log::Fatal("ecl: assets/ecl/host.lua could not be loaded -- no enemy can run\n");
                }
            }
        }
    }
    return g_available;
}

bool Wants(Enemy *enemy)
{
    if (!Available() || !enemy || g_selector == 0)
    {
        return false;
    }
    const i32 stage = g_GameManager.currentStage;
    if (g_selector != 1 && g_selector != stage)
    {
        return false;
    }
    const i32 subId = enemy->currentContext.subId;
    if (g_skipAll || g_skippedAnywhere.count(subId))
    {
        return false;
    }
    if (stage >= 1 && stage <= 8 && g_skippedInStage[stage].count(subId))
    {
        return false;
    }
    return true;
}

// A coroutine for a subroutine, referenced, or zero when there is no such subroutine in Lua.
int MakeThread(i32 subId)
{
    const int table = StageTable(g_GameManager.currentStage);
    if (!table)
    {
        return 0;
    }

    lua_rawgeti(g_state, LUA_REGISTRYINDEX, table);
    lua_pushinteger(g_state, subId);
    lua_rawget(g_state, -2);
    if (!lua_isfunction(g_state, -1))
    {
        lua_pop(g_state, 2);
        Trace("start sub=%d: no such subroutine in stage %d", (int)subId,
              (int)g_GameManager.currentStage);
        return 0;
    }
    lua_remove(g_state, -2);

    // host.lua's function takes the subroutine and returns a coroutine for it.
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, g_hostRef);
    lua_insert(g_state, -2);
    if (lua_pcall(g_state, 1, 1, 0) != LUA_OK)
    {
        Trace("start sub=%d: host failed: %s", (int)subId, lua_tostring(g_state, -1));
        lua_pop(g_state, 1);
        return 0;
    }
    if (!lua_isthread(g_state, -1))
    {
        lua_pop(g_state, 1);
        return 0;
    }
    return luaL_ref(g_state, LUA_REGISTRYINDEX);
}

bool Start(Enemy *enemy)
{
    if (!Available() || !enemy)
    {
        return false;
    }
    Drop(enemy);

    const i32 subId = enemy->currentContext.subId;
    const int threadRef = MakeThread(subId);
    if (!threadRef)
    {
        return false;
    }
    g_callStacks[enemy].clear();
    g_running[enemy] = Running{ threadRef, subId };
    Trace("start sub=%d enemy=%p", (int)subId, (void *)enemy);
    return true;
}
bool StartCallback(Enemy *enemy, i32 subId)
{
    if (!Available() || !enemy)
    {
        return false;
    }
    auto found = g_running.find(enemy);
    if (found == g_running.end())
    {
        // A callback for an enemy whose script is not running through Lua: there is nowhere to put
        // it, and the caller will run it through the interpreter instead.
        return false;
    }

    const int threadRef = MakeThread(subId);
    if (!threadRef)
    {
        return false;
    }
    if (found->second.callbackRef)
    {
        luaL_unref(g_state, LUA_REGISTRYINDEX, found->second.callbackRef);
    }
    found->second.callbackRef = threadRef;
    found->second.callbackSub = subId;

    // The callback starts now, at frame zero, and the caller's clock is held until it returns.
    found->second.callbackClock = 0;
    found->second.callerClock = enemy->currentContext.time.current;
    return true;
}

bool CallbackActive(Enemy *enemy)
{
    auto found = g_running.find(enemy);
    return found != g_running.end() && found->second.callbackRef != 0;
}

// Advances a callback one frame, with the registers the interpreter would have given it.
//
// A callee's locals are its own: the interpreter swaps the argument block aside, runs the callback
// against a fresh one, and puts the script's back. The same swap here is what stops a callback that
// counts in a register from overwriting a counter the script is using.
bool RunCallback(Enemy *enemy)
{
    auto found = g_running.find(enemy);
    if (found == g_running.end() || !found->second.callbackRef)
    {
        return false;
    }

    lua_rawgeti(g_state, LUA_REGISTRYINDEX, found->second.callbackRef);
    lua_State *thread = lua_tothread(g_state, -1);
    lua_pop(g_state, 1);
    if (!thread)
    {
        luaL_unref(g_state, LUA_REGISTRYINDEX, found->second.callbackRef);
        found->second.callbackRef = 0;
        return false;
    }

    const EnemyEclContext scriptContext = enemy->currentContext;
    enemy->currentContext.eclContextArgs = enemy->savedEclContextArgs;
    enemy->currentContext.isPeriodicSub = 1;
    enemy->currentContext.time.current = found->second.callbackClock;

    // Its instructions belong to the callback's subroutine, not to the enemy's.
    g_callStacks[enemy].push_back(found->second.callbackSub);

    g_current = enemy;
    int results = 0;
    const int resumed = lua_resume(thread, g_state, 0, &results);
    g_current = nullptr;

    if (!g_callStacks[enemy].empty())
    {
        g_callStacks[enemy].pop_back();
    }

    // What the callback left in its registers goes back to the place the interpreter keeps them, and
    // the script's own go back where they were. The clock is the script's: a callback does not move
    // it, so that the `at` the script is waiting on is still the one it was waiting on.
    // The callback's clock, carried forward by the frame it just took.
    found->second.callbackClock = enemy->currentContext.time.current + 1;

    // The callback's registers go where the interpreter keeps them; the context, and with it the
    // interpolators and the per-frame routine, stays the enemy's. The caller's clock is held at what
    // it was when the callback began, less the increment this frame is about to add, so that it does
    // not advance while the callback runs.
    enemy->savedEclContextArgs = enemy->currentContext.eclContextArgs;
    const i32 scriptClock = scriptContext.time.current;
    enemy->currentContext = scriptContext;
    enemy->currentContext.isPeriodicSub = 0;

    // What this frame did with the callback, so that a script that stops being resumed can be told
    // apart from one whose callback never ends.
    Trace("callback sub=%d resumed=%d clock=%d", (int)found->second.callbackSub, resumed,
          (int)found->second.callbackClock);

    if (resumed != LUA_YIELD)
    {
        enemy->currentContext.time.current = found->second.callerClock;
        luaL_unref(g_state, LUA_REGISTRYINDEX, found->second.callbackRef);
        found->second.callbackRef = 0;
        return false;
    }

    enemy->currentContext.time.current = scriptClock - 1;
    return true;
}

ZunResult Run(Enemy *enemy)
{
    // One unit of a wait, and the clock given back for it.
    //
    // The interpreter's loop does exactly this before deciding not to run an instruction, and the
    // frame it happens in still advances the clock once, so the pair nets to nothing. Without it the
    // wait would last for ever; without the clock the enemy would age while it waited.
    if (enemy && enemy->currentContext.waitTimer.GetCurrent() > 0)
    {
        enemy->currentContext.waitTimer--;
        enemy->currentContext.time.current--;
        BackendLog::Line("ecl", "wait", "sub=%d t=%d wait=%d", (int)enemy->currentContext.subId,
                         (int)enemy->currentContext.time.current,
                         (int)enemy->currentContext.waitTimer.GetCurrent());
        return ZUN_SUCCESS;
    }

    auto found = g_running.find(enemy);
    if (found == g_running.end())
    {
        return ZUN_ERROR;
    }
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, found->second.threadRef);
    lua_State *thread = lua_tothread(g_state, -1);
    lua_pop(g_state, 1);
    if (!thread)
    {
        Drop(enemy);
        return ZUN_ERROR;
    }

    g_current = enemy;

    // One resume per frame. `at` yields for as long as the clock is behind, so a resume either ends
    // in a wait or in the script finishing; a second resume here would run the next group of
    // instructions in the same frame.
    //
    // A call is not a separate coroutine: `SUB_CALL` runs the callee as an ordinary Lua call inside
    // the same one, so the callee's `at` yields straight out to here and the stack is Lua's own. That
    // is why nothing in this function has to know about calls at all.
    int results = 0;
    const int resumed = lua_resume(thread, g_state, 0, &results);

    // Whether the enemy's clock is moving at all. A script that waits for a time the clock never
    // reaches looks exactly like one that stopped, and the difference is in this number.

    g_current = nullptr;

    // The one subroutine whose whole behaviour is in question, recorded whether or not the general
    // trace is still writing: a log that has filled up looks exactly like code that never ran.

    if (resumed == LUA_YIELD)
    {
        return ZUN_SUCCESS;
    }
    if (resumed != LUA_OK)
    {
        const char *message = lua_tostring(thread, -1);
        Trace("run sub=%d ERROR %s", (int)found->second.subId, message ? message : "(none)");
        Log::Info("ecl: subroutine %d ended: %s", (int)found->second.subId,
                  message ? message : "(no message)");
    }
    Drop(enemy);
    return ZUN_ERROR;
}

bool InsideCall()
{
    return g_insideCall;
}

i32 RunningSubroutine(Enemy *enemy)
{
    auto found = g_running.find(enemy);
    return found == g_running.end() ? -1 : found->second.subId;
}

bool Active(Enemy *enemy){
    return g_running.count(enemy) != 0;
}

void Release(Enemy *enemy)
{
    Drop(enemy);
}

void Shutdown()
{
    for (auto &entry : g_running)
    {
        if (g_state && entry.second.threadRef)
        {
            luaL_unref(g_state, LUA_REGISTRYINDEX, entry.second.threadRef);
        }
    }
    g_running.clear();
    for (auto &entry : g_stages)
    {
        if (g_state && entry.second)
        {
            luaL_unref(g_state, LUA_REGISTRYINDEX, entry.second);
        }
    }
    g_stages.clear();
    if (g_state)
    {
        lua_close(g_state);
        g_state = nullptr;
    }
    g_attempted = false;
    g_available = false;
}
} // namespace EclScript
