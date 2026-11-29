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

// Reporting the sequence of instructions, in the form the Lua interpreter reports it.
//
// The two interpreters are compared by running both and looking at what they did. Each reports one
// line per instruction: the subroutine and depth it was in, the clock it ran at, the instruction's
// name, and its arguments. If the two sequences are the same, the interpreters agree about the
// script -- which is the only thing being asked of them.
//
// This is separate from the trace above. The trace is for reading a run that misbehaved, is written
// to a file, and stops after a while; this is for comparing two runs, goes wherever the caller
// sends it, and stops when the caller says.
namespace EclSequence
{
// A sink for the sequence. Called once per instruction, in execution order.
using Emit = void (*)(const char *line, void *context);

// Starts reporting to `emit`. Passing null stops it.
void Begin(Emit emit, void *context);
void End();

// Whether anything is listening. The interpreter checks this so that it costs nothing when not.
bool Active();

// One instruction, as the interpreter is about to execute it.
void Instruction(Enemy *enemy, const EclRawInstr *instr);

// The name of an instruction, as the enum spells it without its prefix.
const char *NameOf(i32 opcode);

// Formats one report line into `out`. Shared so that both sides can produce the same text from the
// same inputs without duplicating the format.
void Format(char *out, i32 size, i32 sub, i32 depth, i32 time, const char *name, const i32 *args,
            i32 count);
} // namespace EclSequence
} // namespace EclDebug
