// Running the enemy scripts from assets/ecl/ instead of from the binary.
//
// The shape of the thing: a script is a function of one argument, an object whose methods are the
// instructions. Each method call is one instruction, and it is handed straight to the game's own
// switch. The script owns where execution goes; the game owns what an instruction does.
//
// Two directions of traffic:
//
//   ecl_instruction(name, ...)  a script asks the game to perform an instruction
//   ecl_value(register, float)  a script reads a register, for a comparison it makes itself
//
// The second exists because a conditional jump is control flow, and control flow is the script's.
// Everything else the script decides -- the clock, the loops, the calls -- needs nothing from the
// game; only a comparison needs the values, so only a comparison asks.

#include "script/EclScript.hpp"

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

// From TH07_ECL_LUA: 0 nothing, 1 every stage, N only that stage.
i32 g_selector = 0;
bool g_skipAll = false;
std::unordered_set<i32> g_skippedAnywhere;
std::unordered_set<i32> g_skippedInStage[9];

// Opcode by name, built once from the generated table.
std::unordered_map<std::string, i32> g_opcodes;

// One running script.
//
// Enemy cannot carry a flag of its own -- its constructor memsets the whole structure -- so the
// runtime keeps its own table keyed by the enemy's address. An entry records the subroutine it
// belongs to, so that an address reused by a new enemy is not mistaken for the old one.
struct Running
{
    int threadRef;
    i32 subId;
    i32 clock;
};
std::unordered_map<Enemy *, Running> g_running;

// The stage tables, by stage number.
std::unordered_map<i32, int> g_stages;
int g_hostRef = 0;

constexpr i32 MAX_STEPS_PER_FRAME = 4096;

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
    // Opcode zero has no name in the enum; the scripts call it OP0.
    g_opcodes["OP0"] = 0;
}

// Loads a Lua file from the assets into the registry and returns its reference, or 0.
int LoadAsset(const char *name)
{
    u32 size = 0;
    u8 *bytes = AssetStore::Read(name, &size);
    if (!bytes)
    {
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
    if (reference)
    {
        Log::Info("ecl: %s", name);
    }
    return reference;
}

// The enemy the current Lua call belongs to. There is one script running at a time -- a frame runs
// an enemy's script to completion of its turn before the next enemy's -- so a single variable is
// enough, and cheaper than passing the enemy through every call.
Enemy *g_current = nullptr;

// Reads a register through the game's own accessors, so that a script sees what the interpreter
// would have seen: a local of the current call, an enemy field, or one of the game's facts.
int ReadValue(lua_State *L)
{
    const i32 id = (i32)luaL_checkinteger(L, 1);
    const bool isFloat = lua_toboolean(L, 2) != 0;

    if (isFloat)
    {
        // The word arrives as a float, so the register number is its value.
        const i32 register_ = (i32)lua_tonumber(L, 1);
        lua_pushnumber(L, EclManager::GetFloatVarValue(g_current, (f32)register_));
    }
    else
    {
        lua_pushinteger(L, EclManager::GetVarValue(g_current, id));
    }
    return 1;
}

// The clock, read and written through the enemy's own timer.
//
// The script waits for it and the game advances it; both have to be looking at the same number. A
// script that kept its own copy would drift the moment anything else touched the timer -- an
// interrupt, a periodic callback, a wait timer -- and would then run instructions the interpreter
// would not have run.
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

// One instruction, from the script.
//
// It is rebuilt as an EclRawInstr and handed to the game's switch. The arguments arrive as Lua
// values: an integer is an int word, a float is a float word, and a table is a register reference,
// which becomes the pointer the case expects for a destination or the value it expects as a source.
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
    const int count = lua_gettop(L) - 1;

    // Room for the head plus its arguments. The largest instruction takes twelve.
    u8 storage[sizeof(EclRawInstr) + 12 * sizeof(AnyArg)];
    memset(storage, 0, sizeof(storage));
    EclRawInstr *instr = (EclRawInstr *)storage;
    instr->id = (i16)opcode;
    instr->time = (u32)(g_running.count(g_current) ? g_running[g_current].clock : 0);
    instr->skipInstrOnDifficulty = 255;

    const int kept = count < 12 ? count : 12;
    for (int index = 0; index < kept; index++)
    {
        const int position = index + 2;
        const int type = lua_type(L, position);
        if (type == LUA_TTABLE)
        {
            // A register reference. Its number arrives as an integer already.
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
            // A float word whose bits look like a register reference is a register reference; the
            // scripts mark one with a table, so a plain number here is a literal and its mask bit
            // stays clear.
        }
        else
        {
            instr->args[index].i = 0;
        }
    }
    instr->size = (i16)(sizeof(EclRawInstr) + kept * sizeof(AnyArg));

    const ZunResult result = EclManager::ExecuteInstruction(g_current, instr);
    if (result == ZUN_ERROR)
    {
        // The instruction ended the script.
        return lua_error(L);
    }
    return 0;
}

// The runner: loads a stage's script and starts one subroutine.
struct Snapshot
{
    int threadRef;
};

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
                lua_register(g_state, "ecl_value", ReadValue);
                lua_register(g_state, "ecl_clock", GetClock);
                lua_register(g_state, "ecl_set_clock", SetClock);
                BuildOpcodeNames();
                g_hostRef = LoadAsset("ecl/host.lua");
                g_available = g_hostRef != 0;
                if (!g_available)
                {
                    Log::Info("ecl: assets/ecl/host.lua is missing or did not load");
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

    const i32 stage = g_GameManager.currentStage + 1;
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

    const int table = StageTable(g_GameManager.currentStage + 1);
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
        return false;
    }
    lua_remove(g_state, -2);

    // host.lua's function takes the script and returns a coroutine for it.
    // Stack: [host, script] -> call -> [thread].
    lua_rawgeti(g_state, LUA_REGISTRYINDEX, g_hostRef);
    lua_insert(g_state, -2);

    if (lua_pcall(g_state, 1, 1, 0) != LUA_OK)
    {
        Log::Info("ecl: subroutine %d did not start: %s", (int)subId, lua_tostring(g_state, -1));
        lua_pop(g_state, 1);
        return false;
    }
    if (!lua_isthread(g_state, -1))
    {
        lua_pop(g_state, 1);
        return false;
    }

    const int threadRef = luaL_ref(g_state, LUA_REGISTRYINDEX);
    g_running[enemy] = { threadRef, subId, 0 };
    return true;
}

ZunResult Run(Enemy *enemy)
{
    auto found = g_running.find(enemy);
    if (found == g_running.end())
    {
        return ZUN_ERROR;
    }
    Running &running = found->second;

    lua_rawgeti(g_state, LUA_REGISTRYINDEX, running.threadRef);
    lua_State *thread = lua_tothread(g_state, -1);
    lua_pop(g_state, 1);
    if (!thread)
    {
        Drop(enemy);
        return ZUN_ERROR;
    }

    // The script waits on the enemy's own clock, so nothing has to be copied into it here.
    g_current = enemy;

    // Resume until the script yields or ends. A yield means it is waiting for the clock; `at` will
    // yield again next frame if the clock still has not arrived. Bounded so that a loop with no wait
    // in it cannot hold the frame.
    int steps = 0;
    for (; steps < MAX_STEPS_PER_FRAME; steps++)
    {
        if (lua_status(thread) == LUA_OK && lua_gettop(thread) == 0)
        {
            // Not started yet: the first resume runs the script from the top.
        }

        int results = 0;
        const int resumed = lua_resume(thread, g_state, 0, &results);
        if (resumed == LUA_YIELD)
        {
            g_current = nullptr;
            return ZUN_SUCCESS;
        }
        if (resumed != LUA_OK)
        {
            Log::Info("ecl: script ended: %s", lua_tostring(thread, -1));
            Drop(enemy);
            g_current = nullptr;
            return ZUN_ERROR;
        }
        // The script ran to its end.
        break;
    }

    Drop(enemy);
    g_current = nullptr;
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
