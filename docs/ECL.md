# ECL

Enemy behaviour is written in ECL: a list of timed instructions, one subroutine per phase of a fight.
This document describes how the game runs it now.

## The shape of it

The game does not interpret ECL at runtime. Each stage's ECL is transcribed into a Lua file by
`tools/transcribe_stages.py`, and the game runs the Lua.

```
th07.data/ecldataN.ecl   ──transcribe──▶  assets/ecl/ecldataN.lua
                                                  │
                                     assets/ecl/host.lua  (the runtime)
                                                  │
                                     src/script/EclScript.cpp
                                                  │
                                     EclManager::ExecuteInstruction   (what an instruction means)
```

The transcription is one call per instruction, in the same order as the file:

```lua
e:at(150)                       -- wait until frame 150
e:SET_ANM(129)
e:JUMP_IF_GEQ(10013, 60, 156, 52)
if e:took_jump() then
    e:setClock(156)
    goto J1444
end
```

`goto` and labels named after the jump's byte offset (`J1444`) are how control flow is written, because
ECL's jumps are byte offsets and Lua's `goto` is the one construct that matches them without being
rewritten.

## The rule the transcription follows

**One call per instruction. No control-flow rewriting, no dead-code elimination, no inlining.**

An earlier attempt compiled ECL into structured `if`/`while` and was abandoned: the binary interpreter
performs the instructions in the file's order, branches included, and any restructuring changes which
instruction runs at which frame. A transcription that says exactly what the file says cannot be wrong in
that way, and when it is wrong it is wrong visibly.

## How an instruction is executed

`ecl_instruction(name, mask, ...)` reaches `EclScript::Instruction`, which:

1. builds an `EclRawInstr` on the stack from the script's arguments,
2. writes the trace line,
3. applies the difficulty mask exactly as the interpreter does,
4. calls `EclManager::ExecuteInstruction`, which is the switch of what each opcode *means*.

`ExecuteInstruction` was never duplicated: it is the same code the old binary interpreter called.

## Time, waits and jumps

- `e:at(t)` yields until the enemy's clock reaches `t`. `lua_yieldk` with a continuation is required; a
  plain `lua_yield` returns from the C function and the script runs past the wait.
- A jump sets the clock and the cursor: `e:setClock(t)` then `goto`.
- `SET_WAIT_TIMER` is a pause: it ends the frame and each frame of the wait consumes one unit, with the
  clock handed back so that the pair nets to nothing. Ignoring it made the fourth stage run ten times
  the work the interpreter did.
- A conditional's answer comes from the game (`e:took_jump()`), not from the script. The interpreter's
  comparison result is per enemy and is reset for every instruction.

## Subroutines and callbacks

- `e:SUB_CALL(n)` runs the callee as a nested Lua call in the caller's coroutine; `SUB_RET` returns. The
  callee's clock and locals are restored on return.
- A periodic callback is a **call that suspends the caller**, not a second script running beside it: the
  caller resumes when the callback returns. Running the two side by side made the fourth stage's boss
  fire the same pattern repeatedly.
- A callback has its own clock, starting at zero. It does not get its own context: the interpolators,
  animation slots and per-frame routine belong to the enemy, and moving them broke a boss fight.
- `SET_EX_INS` installs a per-frame routine that reads its arguments from the instruction. On the script
  path the instruction is a local, so the enemy keeps a copy; without it the routine read freed stack and
  crashed on the second stage's third spell card.
- `SET_FREEZE_ECL_DURING_BOMB` freezes the script while a bomb is in play. The test is for a bomb, not
  for "the player is not in `ALIVE`": a debug run keeps the player invulnerable and froze Phantasm's
  last spell card for ever.

## Difficulty

Every instruction carries a mask of the difficulties it runs on. A call that carries one — a boss calls
four attack patterns, one per difficulty — is tested before it runs. Treating the mask as a constant ran
the Lunatic patterns on Normal.

## What has been checked

All eight stages were run twice under a fixed seed — once on the scripts, once on the binary interpreter —
with one line per instruction from both, and the two sequences compared per subroutine.

- Stage 2: 38 subroutines identical, no bullet fired by the scripts that the interpreter did not fire.
- Stage 3: 34 identical.
- Stage 4: 55 identical.
- Stage 5: 49 identical.
- Stage 6: 34 identical.
- Extra: 75 identical; 142 distinct bullet, laser and movement instructions on both sides, none one-sided.
- Phantasm: 96 identical; 173 on both sides, none one-sided.
- Stage 1: verified by playing it.

The remaining differences are a spawned enemy's first frame landing at a different point in the
sequence, one-frame clock jitter that does not accumulate, and coverage (one run playing a looping
pattern for longer). None of them is a difference in what is fired or where an enemy goes.

With that evidence the binary interpreter was removed: `EclManager::RunEcl` no longer contains a loop
that walks an ECL file. `ExecuteInstruction` stays, because it is what an instruction means.

## Tools

| Tool | Purpose |
|---|---|
| `tools/transcribe_stages.py` | regenerate all eight stages from `th07.data/ecldataN.ecl` |
| `test/check_transcription.py` | run the headless host and compare instruction by instruction |
| `test/ecl_to_lua_flow.py` | the reader and the emitter the transcription uses |
