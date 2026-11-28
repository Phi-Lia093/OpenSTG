#pragma once

#include "core/inttypes.hpp"

struct Enemy;
struct EclRawInstr;

// Watching an enemy's script run, so a behaviour that is wrong can be read rather than guessed at.
//
// This exists before any change to the interpreter, and for the same reason the animation dump was
// written: a script that runs and does something wrong is indistinguishable from outside from one
// that is not running at all, and the two have nothing in common to fix. The tool is the thing the
// work is checked against, so it comes first.
//
// TH07_ECL_DEBUG=1 turns it on. It writes to ecltrace.txt.
//
// Three records:
//
//   Run      one line per call into the script, with where the enemy is in its script
//   Instr    one line per instruction executed, before it runs
//   Note     anything the caller wants to say, for events that are not an instruction
//
// The instruction record names the opcode and prints its arguments as the words the file stores
// rather than as values, because the same word is an int or a float depending on the opcode and the
// word is what has to match when two implementations are compared.
namespace EclDebug
{
// Whether the trace is on. Read once from the environment.
bool Enabled();

// One call into the script: which instruction is about to run, at what time, in what context.
void Run(Enemy *enemy);

// One instruction about to execute. `instr` is the instruction; `size` is its length in bytes.
void Instr(Enemy *enemy, const EclRawInstr *instr, i32 size);

// A line of the caller's own.
void Note(const char *format, ...);

// Reads the argument words from an instruction, for a caller that wants to report them itself.
// Returns how many there are.
i32 ArgumentCount(const EclRawInstr *instr);
} // namespace EclDebug
