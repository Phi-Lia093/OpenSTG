#pragma once

#include <string>

#include "core/inttypes.hpp"

// What an ECL script can do outside itself.
//
// A script does two kinds of thing. It moves its own instruction pointer -- jumps, calls, waits --
// and that is control flow, which is the interpreter's whole job. And it reaches out to the game:
// spawns a bullet, animates a sprite, draws a random number, asks where the player is. There are
// about a hundred and eighty of those calls, spread across a dozen managers.
//
// Keeping them apart is what makes the interpreter comparable. Control flow is a pure function of
// the file and the instruction pointer; everything else is the game's. If the second kind goes
// through one interface, two implementations of the interpreter -- the one reading the binary and
// the one reading Lua -- can be run side by side against the same record of what was asked for, and
// compared instruction for instruction without either of them touching the game.
//
// It is also the shape a later rework wants: an instruction's meaning becomes a call here rather
// than a call into whichever manager happens to be convenient.
namespace EclHost
{
// One thing a script asked the game to do.
struct Call
{
    // The instruction's name, as the enum spells it without its prefix.
    const char *name;

    // Its argument words, exactly as the file holds them. The same word is an int or a float
    // depending on the instruction, so it is kept as the word rather than as a value.
    const i32 *args;
    i32 count;
};

// Where the calls go.
class Sink
{
  public:
    virtual ~Sink() = default;

    // Called once for every instruction the interpreter executes and does not handle itself.
    virtual void Record(const Call &call) = 0;

    // Called when the interpreter enters, leaves or jumps: the control flow, which both
    // implementations must agree on and which is not a call to the game.
    virtual void Note(const char *what, i32 a, i32 b) = 0;
};

// The sink in use. Never null: it starts as one that does nothing, so an interpreter run without
// anything listening still works.
Sink *Current();

// Replaces the sink, returning the previous one so a caller can put it back.
Sink *Swap(Sink *sink);
} // namespace EclHost
