#pragma once

#include "core/inttypes.hpp"
#include "core/ZunResult.hpp"

struct Enemy;

// Running the enemy scripts from assets/ecl/ instead of from the binary.
//
// The scripts are a transcription: one call per instruction, Lua's own `goto` for a jump, a label per
// jump target. Nothing in them decides anything -- `at` asks whether the clock has reached a time, a
// conditional asks the game what it decided and branches on the answer.
//
// The split between the two sides is the point of the design. The script owns *where execution goes*:
// which instruction runs, when the clock has reached it, whether a jump is taken. The game owns *what
// an instruction means*: each call rebuilds the instruction and hands it to the same switch the binary
// interpreter uses, so the 159 cases were not written a second time and cannot disagree with
// themselves.
//
// TH07_ECL_LUA selects what runs through it -- 0 nothing, 1 every stage, N only stage N -- and
// TH07_ECL_LUA_SKIP leaves individual subroutines on the binary path.
namespace EclScript
{
// Reads the environment once. False means nothing will ever run through Lua.
bool Available();

// Loads a stage's table: its subroutines and its timeline. The timeline is decoded out of the Lua
// table into the flat instruction array the per-frame driver walks, so EnemyManager keeps its shape.
bool LoadStage(i32 stage);

// Whether this enemy's current subroutine should run through Lua.
bool Wants(Enemy *enemy);

// Starts the enemy's current subroutine. False when there is no Lua form for it.
bool Start(Enemy *enemy);

// Runs the script for one frame. ZUN_SUCCESS while it is still running, ZUN_ERROR when it has ended.
ZunResult Run(Enemy *enemy);

bool Active(Enemy *enemy);

// The subroutine the enemy's running coroutine was built for, or -1 when none is running.
//
// A script's position lives in its coroutine, so it belongs to one subroutine. When the engine moves
// an enemy to another one -- `CallEclSub` does it, and every spawn, call, interrupt and callback goes
// through it -- the coroutine has to be replaced, or the enemy keeps running the script it started
// with while its `subId` says otherwise.
i32 RunningSubroutine(Enemy *enemy);

// Whether a script's own call is running. A subroutine that changed while one was is not a reason
// to replace the caller -- the caller is suspended inside it.
bool InsideCall();

// Starts a periodic callback beside the running script.
//
// The callback gets its own coroutine and its own clock; the script keeps its own, so an enemy that
// is waiting in the middle of its script is still waiting there when the callback has finished.
// Returns false when the callback has no Lua form, in which case the caller should run it through
// the interpreter as it always did.
bool StartCallback(Enemy *enemy, i32 subId);

// Advances the callback if one is running. True while one still is.
bool RunCallback(Enemy *enemy);

bool CallbackActive(Enemy *enemy);

void Release(Enemy *enemy);

void Shutdown();
} // namespace EclScript
