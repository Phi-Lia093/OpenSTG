#pragma once

#include "core/inttypes.hpp"

// Switches for getting through a stage quickly, for recording what it runs.
//
// None of this is a feature. A stage is the only thing that produces a trace of its scripts, and
// playing one carefully enough to reach the end takes minutes during which nothing can be worked
// on. These settings make that quicker, and they are read from the environment so they exist only
// while a variable is set.
//
//   TH07_DEBUG_GOD=1        the player cannot be killed
//   TH07_DEBUG_STAGE=n      start a run at stage n (1..8), rather than from the menu's stage 1
//   TH07_DEBUG_SPEED=x      multiply how fast the game runs; 4 makes a stage take a quarter as long
//   TH07_DEBUG_QUIT_AT_END=1  close the game when a stage is finished, rather than showing the result
//
// They are deliberately kept together and apart from the game: everything that reads one asks this
// module, so what a debug run does is in one file rather than scattered through the systems it
// reaches into.
namespace Debug
{
// Whether the player can be killed.
bool GodMode();

// The stage to start at, or 0 for the one the menu chose.
i32 StartStage();
i32 Difficulty();
bool UnlockEverything();
bool NoPauseOnBlur();

// How many times faster than normal to run, or 0 for normal speed.
f32 SpeedMultiplier();

// Whether to close the game when a stage is finished.
bool StopAfterStage();

// Reads the environment. Called once, before anything asks.
void ReadEnvironment();
} // namespace Debug
