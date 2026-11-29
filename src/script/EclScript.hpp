#pragma once

#include "core/inttypes.hpp"
#include "core/ZunResult.hpp"

struct Enemy;

// Running the enemy scripts from assets/ecl/ instead of from the binary.
//
// The split: the Lua script owns the control flow -- which instruction comes next, when the clock
// has reached it, whether a jump is taken -- and the game owns what an instruction means. The game's
// meaning is its own switch, `EclManager::ExecuteInstruction`, which already knows what every opcode
// does against the live managers.
//
// The two meet in `at(t)`. The binary interpreter decided whether to run an instruction by comparing
// its time with the clock; here `at` yields while the enemy's clock is behind the time asked for,
// and the frame loop resumes it once the clock has caught up. Same decision, expressed as a
// coroutine rather than a cursor.
//
// What this costs and what it buys: an instruction is rebuilt from the script's arguments and handed
// to the switch, so each one costs a Lua call and a small assembly step. What it buys is that the
// scripts are text a reader can follow, and that the 159 cases did not have to be written twice.
//
// TH07_ECL_LUA selects what runs through it:
//
//   0        nothing -- the binary interpreter, exactly as before
//   1        every stage
//   N        only the stage numbered N
//
// TH07_ECL_LUA_SKIP leaves subroutines to the binary interpreter, as `3:58` for one or `58` for one
// in every stage. A single subroutine that misbehaves can be dropped without giving up the rest.
namespace EclScript
{
// Whether anything is available. Reads the environment once.
bool Available();

// Whether this enemy's current subroutine should run through Lua.
bool Wants(Enemy *enemy);

// Starts the enemy's current subroutine. Returns false when there is no Lua form for it, in which
// case the caller keeps the binary path.
bool Start(Enemy *enemy);

// Runs the script as far as this frame allows. Returns ZUN_SUCCESS while it is still running and
// ZUN_ERROR when it has ended -- what the interpreter's own answer meant.
ZunResult Run(Enemy *enemy);

// Whether this enemy is running a Lua script.
bool Active(Enemy *enemy);

// Drops whatever the enemy holds.
void Release(Enemy *enemy);

// Closes the Lua state.
void Shutdown();
} // namespace EclScript
