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

#include <SDL3/SDL_stdinc.h>
extern "C"
{
#include <lua/lua.h>
#include <lua/lauxlib.h>
#include <lua/lualib.h>
}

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

// One running script.
struct Running
{
    int threadRef;
    i32 subId;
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
    const char *selector = SDL_getenv("TH07_ECL_LUA");
    g_selector = selector ? (i32)atoi(selector) : 0;
    if (g_selector == 0)
    {
        return;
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

int TookJump(lua_State *L)
{
    lua_pushboolean(L, g_jumped ? 1 : 0);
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
    const int count = lua_gettop(L) - 3;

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

    // The interpreter skips it the same way here, so that both paths make the same decision in the
    // same place rather than one of them doing it in the script.
    if ((instr->skipInstrOnDifficulty & g_GameManager.difficultyMask) == 0)
    {
        return 0;
    }

    const int kept = count < MAX_ARGS ? count : MAX_ARGS;
    for (int index = 0; index < kept; index++)
    {
        const int position = index + 4;
        const int type = lua_type(L, position);
        if (type == LUA_TTABLE)
        {
            // A register reference: the number the script named, and the mask bit that says so.
            lua_getfield(L, position, "r");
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

    // A case that computes the cursor from the instruction's address can only do that when the
    // instruction is in the file; this one is on the stack, and the script owns the cursor.
    Enemy *const previous = g_current;
    EclManager::RunningFromScript = true;
    const ZunResult result = EclManager::ExecuteInstruction(g_current, instr);
    EclManager::RunningFromScript = false;
    g_current = previous;

    if (result == ZUN_ERROR)
    {
        lua_pushliteral(L, "the instruction ended the script");
        return lua_error(L);
    }

    // A conditional jump decided something; remember what, so that `took_jump` can report it.
    if (opcode >= ECL_JUMP_IF_EQ && opcode <= ECL_JUMP_IF_GEQ_FLOAT)
    {
        g_jumped = EclManager::LastComparisonHeld;
    }
    return 0;
}

// The subroutine a call names, as a Lua function the caller can run directly.
int Subroutine(lua_State *L)
{
    const i32 subId = (i32)luaL_checkinteger(L, 1);
    const int table = StageTable(g_GameManager.currentStage);
    if (!table)
    {
        lua_pushnil(L);
        return 1;
    }
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, table);
    lua_pushinteger(g_state, subId);
    lua_rawget(g_state, -2);
    lua_remove(g_state, -2);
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
    g_EclManager.CallEclSub(&g_current->currentContext, (i16)subId);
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
}
} // namespace

bool Available()
{
    if (!g_attempted)
    {
        g_attempted = true;
        ReadEnvironment();
        if (g_selector != 0)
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
                lua_register(g_state, "ecl_subroutine", Subroutine);
                lua_register(g_state, "ecl_enter_sub", EnterSub);
                lua_register(g_state, "ecl_leave_sub", LeaveSub);
                BuildOpcodeNames();
                g_hostRef = LoadAsset("ecl/host.lua");
                g_available = g_hostRef != 0;
                Log::Info("ecl: scripts from assets, selector %d, host %s", (int)g_selector,
                          g_available ? "loaded" : "MISSING");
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

bool Start(Enemy *enemy)
{
    if (!Available() || !enemy)
    {
        return false;
    }
    Drop(enemy);

    const int table = StageTable(g_GameManager.currentStage);
    if (!table)
    {
        return false;
    }

    const i32 subId = enemy->currentContext.subId;
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, table);
    lua_pushinteger(g_state, subId);
    lua_rawget(g_state, -2);
    if (!lua_isfunction(g_state, -1))
    {
        lua_pop(g_state, 2);
        Trace("start sub=%d: no such subroutine in stage %d", (int)subId,
              (int)g_GameManager.currentStage);
        return false;
    }
    lua_remove(g_state, -2);

    // host.lua's function takes the subroutine and returns a coroutine for it.
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, g_hostRef);
    lua_insert(g_state, -2);
    if (lua_pcall(g_state, 1, 1, 0) != LUA_OK)
    {
        Trace("start sub=%d: host failed: %s", (int)subId, lua_tostring(g_state, -1));
        lua_pop(g_state, 1);
        return false;
    }
    if (!lua_isthread(g_state, -1))
    {
        lua_pop(g_state, 1);
        return false;
    }

    const int threadRef = luaL_ref(g_state, LUA_REGISTRYINDEX);
    g_running[enemy] = { threadRef, subId };
    Trace("start sub=%d enemy=%p", (int)subId, (void *)enemy);
    return true;
}

ZunResult Run(Enemy *enemy)
{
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

    g_current = nullptr;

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

bool Active(Enemy *enemy)
{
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
