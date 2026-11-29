# ECL

Enemy scripts. The original game stores them as `ecldataN.ecl`, a binary format: a header naming how
many subroutines and timelines there are, a table of offsets, then for each subroutine a run of
fixed-size instructions with variable argument tails. `assets/ecl/` holds them as Lua instead.

## The form

An instruction is a call, and its time is a wait:

    e:at(0)
    e:SET_ANM(0)
    e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
    e:at(3)
    while ... do
      e:SET_CLOCK(0)
      e:SPAWN_PARTICLES(20, 4, -1)
      e:jumped("DEC_JUMP", 3, 0)
    end

Three things about the original have to be said in Lua's own terms, because Lua has no cursor to
move:

| Original | Here |
| --- | --- |
| A backwards jump | A loop, with the clock reset by `e:setClock` at the top of each pass |
| A forwards jump | The middle of an `if`/`else`; what it skips is the then-path |
| A conditional jump | `e:compare(a, op, b, name, isFloat)` as an `if` -- the block runs when the comparison does **not** hold |
| An instruction only some difficulties reach | `e:only(mask).NAME(...)`; always reported, effective where the mask matches |
| A subroutine call | A function call: Lua nests it, and the callee gets fresh locals and a clock at zero |
| A return | `return`; what follows it in the file belongs to another path |

`e:jumped` exists for one reason: the game's trace has a line for the jump on every pass, so a loop
that stayed silent would disagree with it from the second pass on.

## How it is checked

`test/compare_run.py` runs a subroutine under `test/vm/ecl_runner.lua` and compares what it reports
against a recording of the game doing the same thing, instruction for instruction -- name, order,
clock, and which subroutine each instruction belongs to. The recording is `TH07_ECL_DEBUG=1`'s
`ecltrace.txt`, cut at the point the stage starts over and archived under `.tools/traces/`.

The first stage, on Lunatic:

| | Count |
| --- | --- |
| Subroutines in the trace | 47 |
| Agree instruction for instruction | **39** |
| Cannot be checked | 8 |

The eight that cannot be checked fail for three reasons, none of them a conversion fault:

* **A variable the caller sets.** Subroutine 2 counts a loop down from a variable that every
  subroutine of an enemy shares -- `10029` -- and the only thing that sets it is the stage's wave
  scheduler. Subroutines 20, 29, 39, 42 and 55 call it; started on their own they read zero and the
  loop does not run. The trace shows the loop running 116 times, so the value is known, but a
  comparison that begins mid-script has no way to be given it.

* **An interrupt the engine raises.** Subroutine 31 is a boss that fills in its interrupt table,
  moves into place, then waits at a jump back to itself with a clock it will never reach. What runs
  next -- subroutine 38, at depth one -- starts when the boss's health or timer crosses a threshold.
  That is the game's business, not the script's.

* **A draw whose seed is not recorded.** Subroutines 36 and 41 branch on a random number. The
  generator is a plain sixteen-bit LCG and is reproduced exactly, but the seed the recording was
  played with was not kept, and a seed that satisfies the branches seen in one subroutine does not
  satisfy another.

## The instruction set

All 158 instructions the format defines are implemented. Twelve are conditional jumps, which the
converter writes as an `if`; three are exits, which the runner handles; the remaining 143 have a
method. `test/instruction_audit.py` holds the count so it does not drift.

Nineteen of them no recorded stage reached. Those were written from the interpreter's own switch
rather than from a trace, so they are implemented but unchecked: a script that names one runs
instead of stopping, and a fault in one would be found by a recording that reached it.

## Converting another stage

    python test/convert_stage.py ecldata2        # the whole stage as Lua
    python test/build_stage.py  ecldata2         # with test/manual spliced in
    python test/compare_run.py --stage test/ecldata2_lua.lua --sub 1 --difficulty 3

A subroutine the generator mis-nests is written by hand as `test/manual/N.lua` -- a bare
`return function(e) ... end` with a comment saying what the subroutine does and why the generator
could not express it -- and `build_stage.py` splices it in. When a stage's count is as high as it can
be, `tools/promote_ecl.py N` moves it into `assets/ecl/`.
