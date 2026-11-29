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

// Whether this enemy's current subroutine should run through Lua.
bool Wants(Enemy *enemy);

// Starts the enemy's current subroutine. False when there is no Lua form for it.
bool Start(Enemy *enemy);

// Runs the script for one frame. ZUN_SUCCESS while it is still running, ZUN_ERROR when it has ended.
ZunResult Run(Enemy *enemy);

bool Active(Enemy *enemy);

void Release(Enemy *enemy);

void Shutdown();
} // namespace EclScript
