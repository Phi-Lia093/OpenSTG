# ECL

Enemy scripts. The original game stores them as `ecldataN.ecl`, a binary format: a header naming how
many subroutines and timelines there are, a table of offsets, then for each subroutine a run of
fixed-size instructions with variable argument tails.

`assets/ecl/` holds them as Lua instead -- all eight stages, 762 subroutines -- and this document is
the plan for what that Lua has to look like for the game to run it. The first attempt is described
at the end, because what went wrong in it is the reason for everything above it.

## Where this stands

The scripts exist and are checked. Nothing in the game reads them yet: `src/` runs the binary
interpreter it always had, and `TH07_ECL_LUA` does not exist.

What is here:

| | |
| --- | --- |
| `assets/ecl/ecldata1..8.lua` | 762 subroutines, converted from the binary |
| `test/manual/<stage>/` | the four subroutines the converter could not express, written by hand |
| `test/compare_interpreters.py` | runs the game's interpreter headless and compares it with the Lua one |
| `test/build_headless.py` | builds the game's interpreter as a standalone program |

The comparison is what makes the rest possible. Both interpreters read the same file and the same
enemy, and each reports one line per instruction; if the sequences match, they agree about the
script. It covers every branch, including the ones a recording never took, because both sides are
given the same starting state rather than being replayed from a play-through.

## The fault that ended the first attempt

The first attempt wrote jumps as Lua structures: a backwards jump became a `while` or a `repeat`, a
forwards one became an `if`/`else`, and a conditional became a Lua comparison. That is a rewrite of
the program in a different language, and it failed for a reason that should have been obvious before
it was tried:

**The interpreter's time model and a coroutine's do not agree.**

The interpreter runs one instruction, then asks whether the *next* instruction's time has come. If it
has, that one runs too, in the same frame. Several instructions with the same `time` all run in one
pass. A coroutine that waits with "yield while the clock is behind `t`" has to make the same decision
at exactly the same places, and every place it made it differently was a difference in behaviour --
one that the comparison saw immediately but that could only be fixed by finding the place.

The rewrite also destroyed the one property that made the conversion checkable: a Lua structure does
not say which instruction is at which offset, so an instruction that ran at the wrong moment could
not be traced back to the instruction it was supposed to be.

ANM does not have this problem, and its solution is the one to copy. See below.

## What ANM does, and whether ECL can do the same

ANM's scripts are also Lua and also ran into this. Its answers:

| Problem | ANM's answer |
| --- | --- |
| A jump changes where execution goes | Lua's own `goto` to a `::label::`, one label per jump target |
| A jump changes the clock as well | `SET_CLOCK(t)` then `goto`, emitted together, never separated |
| Waiting for a time | `s:at(t)` yields with **`lua_yieldk` and a continuation** |
| An interrupt resumes somewhere else | the coroutine is built again with the label as its entry point |

The `at` one is the subtle one and is worth stating plainly, because it is where a naive
implementation looks right and is not: a C function that yields with plain `lua_yield` does not run
again when it is resumed. The resume returns *from* the function, and the script carries on past the
wait. `lua_yieldk` with a continuation is what makes the wait actually wait.

ANM's `JUMP_IF_*` opcodes are not turned into Lua `if` statements at all. They are instructions,
dispatched by name like every other, and the *jump* is the `goto` the script was written with. The
comparison between a condition and the branch it takes is not Lua's business.

**ECL is the same shape and can be written the same way.** Both are linear instruction streams with
timed instructions, jumps that set a clock, and conditionals that decide whether the next instruction
runs. Neither has a call stack the language has to model. The differences are small:

| | ANM | ECL |
| --- | --- | --- |
| Time check | instruction's time against the VM's clock | same |
| Jump | sets the clock, then moves | same |
| Label targets | named by offset | same |
| Interrupts | rebuild the coroutine at a label | a call: the target is pushed and a `SUB_RET` returns to it |
| Subroutine calls | none | `SUB_CALL` / `SUB_RET` |

The call stack is the one thing ECL has that ANM does not, and it is where the design below spends
its effort.

## The rule for the new plan: one call per instruction, no rewriting

**Every instruction in the binary is one method call in the Lua, and the Lua contains nothing else.**

No `while`. No `repeat`. No `if`. No `and`/`or` that stands in for a branch. The only Lua the file
contains is:

    e:at(0)
    e:SET_ANM(0)
    e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
    e:MOVE_DIR_TIME(60, 4, 1.5708, 2.8)
    e:at(60)
    e:SET_CLOCK(3)
    goto J244
    ::J268::
    e:SPAWN_PARTICLES(20, 2, -1)

Each line is one instruction, in the order the binary has them, with the arguments the binary has.
`::J<offset>::` is a jump target; `goto J<offset>` is a jump. The offset is the instruction's offset
in its own subroutine, so a label can be found from the binary without a search.

**Conditional jumps are instructions, not branches.** `e:JUMP_IF_NEQ(a, b, t, distance)` asks the game
to evaluate the comparison and, if it holds, to move the cursor — the same thing the binary does. When
it does not hold, execution simply continues to the next line, which is the next instruction. The
script never decides anything; it only says what the file says.

**What this buys.** The Lua becomes a transcription, so the comparison between it and the binary is a
comparison of one line against one instruction, position by position. A difference is a difference in
one instruction, not in how a structure was chosen. And a script that is being driven incorrectly can
be read against the binary directly, line by line, without having to reason about control flow at all.

## How execution works

The cursor is the coroutine's position. `at(t)` is the only thing that moves time forward, and
`lua_yieldk` is what makes it wait; everything else runs straight through.

    frame:
        resume the coroutine
        it runs `at`, `at` yields when the clock is behind
        it runs the instructions of the time it reached, one call each
        it reaches the next `at`, which yields

That is exactly what the interpreter's loop does — one time's instructions per frame — because the
`at`s are at the same places the interpreter's time checks are.

**Jumps** are `goto`, so the coroutine's position is the program's position and no cursor variable
exists on either side.

**Calls.** `SUB_CALL` cannot be a Lua call — the callee is a numbered subroutine, not a function
value, and `SUB_RET` has to return to the caller's *next instruction*. Two ways to do it:

1. **A stack of coroutines.** `SUB_CALL` pushes the current coroutine and starts the callee's; the
   runner resumes whichever is on top; `SUB_RET` pops. Simple, and the position is still the
   coroutine's.
2. **An index stack in the runner.** `SUB_CALL` records a return point — the label of the next
   instruction — and a `goto` to the callee's entry. `SUB_RET` reads the top and jumps there.

(1) is closer to what the binary does and needs no return labels in the file; (2) keeps everything in
one coroutine. The plan is to start with (1), because it makes `SUB_RET` a real return rather than a
computed jump, and a computed jump is the kind of thing that is right until it is not.

## What the converter has to produce

The converter changes in one way: it stops interpreting control flow and starts emitting it.

| Binary | Lua |
| --- | --- |
| any instruction | one method call, arguments as the file holds them |
| `JUMP` (sets clock, moves) | `e:SET_CLOCK(t)` then `goto J<target>` |
| `DEC_JUMP` | `e:DEC_JUMP(r, t, distance)` then `goto J<target>` — the counter is the game's |
| `JUMP_IF_*` | one call; the game decides and moves the cursor |
| every jump target | a `::J<offset>::` label |
| `SUB_CALL` | `e:SUB_CALL(n)` |
| `SUB_RET` | `e:SUB_RET()` |
| `END` | `e:END()` |

Nothing is folded, merged, or simplified. A `JUMP` that goes backwards produces a `goto` backwards,
which is legal Lua and needs no loop construct.

## How it is checked

Two levels, and the first is the one that matters.

**At conversion time**, `test/compare_interpreters.py` runs the game's interpreter (built standalone
by `test/build_headless.py`, no window, no SDL) and the Lua one over the same subroutine, both given
the same enemy and difficulty, and compares their instruction sequences line by line: subroutine,
depth, clock, instruction name, argument words. This covers every subroutine and every branch, not
just the ones a recording reached.

**In the game**, both interpreters run side by side on the same script — one writing, one watched —
and their enemy state is compared field by field after each frame. This is the check the first
attempt never got to, because the two were never running the same instructions per frame to begin
with.

The switch for the in-game run is three-valued so that a single subroutine can be the only one using
the scripts:

    TH07_ECL_LUA=0        nothing; the binary interpreter, exactly as before
    TH07_ECL_LUA=1        every subroutine that has a Lua form
    TH07_ECL_LUA=3        only the stage numbered 3

with `TH07_ECL_LUA_SKIP` naming subroutines to leave on the binary path.

## Order of work

1. Write the Lua form of one small subroutine by hand — `ecldata1.ecl`'s subroutine 3, which is
   `SET_ANM`, `MOVE_DIR_TIME`, a wait, a random angle, a bullet pattern and an `UNIMP` — and check it
   against the binary with the headless comparison. This settles the shape of the file.
2. Add `SUB_CALL`/`SUB_RET` and check a subroutine that calls another.
3. Change the converter to emit that shape, and re-check all eight stages.
4. Put the runtime in the game behind `TH07_ECL_LUA`, one stage at a time, starting with the stage
   whose subroutines most agree.

Each step is checked before the next one is started. That is the part the first attempt got wrong:
it changed the converter, the runtime and the game together, and when the result misbehaved there was
no way to tell which of the three had done it.

## What the first attempt got right, and should be kept

- **One call per instruction, and the game performs it.** The scripts are a transcription of names and
  arguments; the meaning of an instruction stays in the game's own switch, which is where it is
  already correct. 159 cases were not rewritten.
- **`lua_yieldk` with a continuation for `at`.** A plain `lua_yield` in a C function does not resume
  into the function; the wait does not wait.
- **The headless interpreter as a comparison target.** `test/build_headless.py` builds every source
  file in the game against a different `main`, and the interpreter runs with no window, no SDL and no
  renderer.

## What it got wrong, in one line

It rewrote control flow into Lua structures instead of transcription, and then could not make the
coroutine's time agree with the interpreter's — so every difference between them looked like a script
that was wrong, and none of them could be traced back to an instruction.
