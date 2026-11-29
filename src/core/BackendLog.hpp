#pragma once

#include "core/inttypes.hpp"

struct Enemy;
struct AnmVm;
struct EclRawInstr;

// One line per event, the same shape whichever system produced it.
//
// Two runs of the same stage are compared line by line, so what is written has to be a function of
// the state and not of anything that differs between runs -- no pointers, no timings. Every line is
//
//     <frame> <system> <what> <fields...>
//
// with fields as `name=value`. A system that writes its own format would make the two traces
// comparable only by a reader, and the point of this is that a program can compare them.
namespace BackendLog
{
// TH07_BACKEND_LOG=1. Read once; off means every call below is a single branch and nothing is ever
// opened.
bool Enabled();

// The frame counter the lines are stamped with. Advanced once a frame by the game loop.
void AdvanceFrame();
u32 Frame();

// A line about a system. `system` names whom, `what` names the event.
void Line(const char *system, const char *what, const char *format, ...);

// An AnmManager call: which call, which view model, and which animation it was asked for.
//
// `slot` is a small number the caller derives from the object it owns -- an enemy's index and which
// of its view models -- rather than an address, because two runs of the same binary put the same
// objects at different addresses and a trace naming one cannot be compared with the other.
void Anm(const char *call, i32 slot, i32 anmIdx, const char *format, ...);

// An ECL instruction, as the game received it, with every argument in both views.
// `subId` is the subroutine that is running the instruction -- the innermost one, when a script has
// called another. It is not the same as the enemy's `currentContext.subId`, which is the script the
// enemy belongs to and does not change while a callee runs.
void Instruction(Enemy *enemy, i32 subId, EclRawInstr *instr, i32 argCount, const char *name);

// Closes the file, so that a run that exits normally leaves nothing buffered.
void Shutdown();
} // namespace BackendLog
