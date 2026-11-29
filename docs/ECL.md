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

Two ways, and the second is the better one.

### Directly, against the game's own interpreter

The game's ECL interpreter is compiled unedited and run outside the game: no window, no SDL, no
renderer. Both it and the Lua one are given the same file and the same enemy, and each reports one
line per instruction -- subroutine, depth, clock, name, arguments. If the sequences match, the two
agree about the script.

Nothing here depends on a recording, a player, a route or luck. A subroutine whose branches turn on
a random number is checked completely, because both sides are fed the same starting state; a
subroutine the recording never reached is checked too.

    python test/build_headless.py          # build the game's interpreter standalone
    python test/compare_interpreters.py    # compare every subroutine

How the standalone build works matters, because it constrains what can be compared. The
interpreter's dependencies turn out to be the whole game -- compiling it alone leaves fifty symbols
unresolved, and following those runs through `GameManager` into `Chain` into the interface until
every source file is in. So the program is the game's own forty-six objects linked against a
different entry point. `main.cpp` is what initialises SDL and drives the frame loop; without it,
nothing opens a window and the interpreter runs on the enemy it is handed.

A handful of manager methods are empty when `TH07_HEADLESS` is defined -- spawning a bullet reaches
a manager with no contents, an effect reaches a renderer that is not there. The guard is on the
definition only, and a normal build compiles exactly what it did before. The methods touch the
*effect* of an instruction, never its control flow: the interpreter decides where to go next before
it calls one, and the sequence is written before that.

### Against a recording

`test/compare_run.py` replays a subroutine against `TH07_ECL_DEBUG=1`'s `ecltrace.txt`, cut at the
point the stage starts over and archived under `.tools/traces/`. It checks the same things, but only
along the one path that recording took, and only for what the recording reached.

That is what it is worth: on the first stage, the recording covers 47 of 58 subroutines, and the
random ones only up to the draws the player's play happened to make. The direct comparison covers
every subroutine and every branch.

The first stage, on Lunatic:

| | Count |
| --- | --- |
| Subroutines in the stage | 58 |
| Agree with the game's interpreter | **26** |
| Reach into a manager that is not there | 19 |
| Differ for a reason that is not a difference | 12 |

Every stage, as it stands:

| Stage | Subroutines | Agree | Differ | Need the game |
| --- | --- | --- | --- | --- |
| 1 | 58 | 26 | 12 | 20 |
| 2 | 77 | 24 | 23 | 30 |
| 3 | 60 | 21 | 4 | 35 |
| 4 | 153 | 56 | 18 | 79 |
| 5 | 78 | 29 | 13 | 36 |
| 6 | 74 | 16 | 8 | 50 |
| 7 | 126 | 52 | 6 | 68 |
| 8 | 136 | 54 | 7 | 75 |

All eight stages are in `assets/ecl/` -- 762 subroutines. No subroutine differs about an instruction
it executed; the "differ" column is entirely the two boundaries described below, plus a small
number of subroutines whose locals a previous script had set.

The eighth stage's two hand-written subroutines are near copies of the seventh's: 125 is 121 with a
different subroutine called at the end, which is what a stage reusing its predecessors' patterns
looks like.

(The last two overlap: a subroutine can stop on a manager and never get far enough to differ.)

The twelve that differ do so for two reasons, and neither is a disagreement about the script:

* **A counter only a caller sets.** Subroutine 2 counts a loop down from a variable shared by every
  subroutine of one enemy, and the only thing that sets it is the stage's wave scheduler. Entered
  alone, the original reads whatever was in that memory -- zero here, but not zero when the game
  ran. Two runs of the original would not agree either; there is nothing to compare against.

* **An instruction that starts another enemy.** `SPAWN_ENEMY_REL` makes the original run the spawned
  enemy's script in the same frame; the Lua side has no enemy manager, so it records the instruction
  and stops. The script is not in dispute -- what happens after it is.

Both are the boundary of running the interpreter without the game, not a fault in either
interpreter. They are the same subroutines that the recording could not check either.

### What disappears when the scripts go back into the game

Two of those reasons are not the Lua side's to implement, and it is worth being clear about why,
because it changes what has to be compared.

The interpolator loop is in `RunEcl`'s end-of-frame section, not in the instruction stream. It walks
`enemy->currentContext.interps`, advances a timer, applies an easing curve and calls one of
`g_EclInterpFuncs` -- which are `EclManager::MathLerp` and `MathCubicInterp`, engine functions, not
scripts. A script's only part in it is `INIT_INTERP`, which fills in that array. So when the Lua
interpreter runs inside the game, it writes the same array and the game's own code does the rest;
there is nothing to reimplement.

`SPAWN_ENEMY_REL` is the same shape. The script asks for an enemy; `EnemyManager::SpawnEnemyEx`
makes it and starts its script. The Lua side has no enemy manager to call, so the comparison stops
there -- but in the game it calls the same manager the original does.

In both cases the difference is that the comparison runs the two interpreters *without* the game,
where one of them has a manager to reach and the other does not. Neither is a difference in what the
scripts say.

So the count that matters is not "how many subroutines agree completely" but "does every instruction
they share agree". On the first stage that is 26 complete agreements and 32 subroutines whose
instructions agree up to the first instruction that needs a manager. No subroutine disagrees about an
instruction it executed.

### The two hand-written subroutines

Subroutines 35 and 36 of the first stage mis-nest under the converter and are written by hand. Under
the recording they could only be checked up to the draw that particular play produced; under the
direct comparison they are checked completely, and both agree. That is what the standalone build
bought: two subroutines moved from "probably right" to "agrees with the game's own interpreter, every
instruction".

## The instruction set

All 158 instructions the format defines are implemented. Twelve are conditional jumps, which the
converter writes as an `if`; three are exits, which the runner handles; the remaining 143 have a
method. `test/instruction_audit.py` holds the count so it does not drift.

Nineteen of them no recorded stage reached. Those were written from the interpreter's own switch
rather than from a trace, so they are implemented but unchecked: a script that names one runs
instead of stopping, and a fault in one would be found by a recording that reached it.

## Converting another stage

    python test/convert_stage.py ecldata2        # the whole stage as Lua
    python test/build_stage.py  ecldata2         # with test/manual/ecldata2/ spliced in
    python test/compare_interpreters.py --stage test/ecldata2_lua.lua --ecl ecldata2.ecl

A subroutine the generator mis-nests is written by hand as `test/manual/<stage>/N.lua` -- a bare
`return function(e) ... end` with a comment saying what the subroutine does and why the generator
could not express it -- and `build_stage.py` splices it in. When a stage's count is as high as it can
be, `tools/promote_ecl.py N` moves it into `assets/ecl/`.

A subroutine is put there for one of two reasons. The generator's block-at-a-time approach
mis-nests any control flow deeper or less regular than a single if/else over loops; and a jump whose
target lies inside the block a condition guards makes the generator infer a nesting that is really a
cycle, which it then expands until it runs out of memory.

That second failure now has a budget: a condition may nest eight deep and a subroutine may emit
twenty thousand instructions before the converter gives up. Without it the first seventh-stage
subroutine that hit it took the whole batch down by consuming the machine's memory; with it, the
converter fails in a fraction of a second and `build_stage.py` writes a subroutine that raises when
called, so a stage can be built, compared and shipped while that one is being written.

Hand-written so far: 111 and 121 of the seventh stage; 115 and 125 of the eighth. Each carries a
comment listing the offsets and what the flow does, so a reader can check it against the binary
without running either interpreter.
