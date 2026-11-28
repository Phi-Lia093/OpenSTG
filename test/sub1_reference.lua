-- One ECL subroutine, and what each instruction in it means.
--
-- This is the worked example the Lua interpreter is built against. It is the first subroutine of
-- the first stage -- a small enemy that spawns particles in a loop, appears, waits, and dies --
-- chosen because its binary form is short enough to check by hand and its trace is a clean
-- sequence to compare against.
--
-- The instruction set is the fifteen opcodes this subroutine uses. The rest of the hundred and
-- fifty-nine come after these agree.
--
-- Two things about the form:
--
--   * `e:at(t)` waits for the script clock to reach t. The binary interpreter does not wait; it
--     advances a cursor while `time == instr->time`, and the subroutine is a list of instructions
--     sharing times. Written against a clock, a run of instructions with the same time is a run of
--     calls between two `at`s.
--
--   * A jump names where it goes as a byte offset from the start of the subroutine, which is what
--     the binary stores, adjusted by where the jump itself sits. The offsets are kept in the Lua
--     rather than turned into labels so that a jump can be checked against the file it came from.

return {
  -- The enemy whose behaviour this describes.
  [1] = function(e)
    e:at(0)
    -- id 95: point the enemy at an animation. The argument is an index into the enemy animations,
    -- which start after the game's own, so the interpreter adds its base.
    e:SET_ANM(0)

    -- id 101: three floats, the hitbox's half-extents.
    e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)

    -- id 98: three shorts packed into one word: the animations played as it dies, in order.
    e:SET_DEATH_ANM(768)

    -- id 116: whether the enemy can be killed at all.
    e:SET_ENEMY_CAN_DIE(0)

    -- id 137: whether it vanishes when it leaves the playfield.
    e:SET_DESPAWN_ON_OOB(1)

    -- id 132: whether bullets pass through it.
    e:SET_HAS_NO_COLLISION(1)

    -- id 140: four floats, a colour multiplier applied to every effect from here on.
    e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1.0, 1.0, 1.0)

    -- id 117: spawn particles. Type, count, and a colour word whose -1 means "the default".
    e:SPAWN_PARTICLES(20, 64, -1)

    -- id 4: write an integer. The first argument is a register reference -- the mask bit says so
    -- -- and the second is the value.
    e:SET_INT(10012, 133)

    e:SPAWN_PARTICLES(20, 4, -1)

    -- The loop. id 3 counts a register down and jumps back until it reaches zero; the loop runs
    -- 133 times, once per count, which the trace shows as 133 pairs of these two instructions.
    e:at(3)
    e:DEC_JUMP(0, 176, 10012)

    e:SET_INT(10012, 700)
    e:SPAWN_PARTICLES(20, 2, -1)

    e:at(6)
    e:DEC_JUMP(3, 244, 10012)

    e:SET_INT(10012, 60)
    e:SET_FLOAT(1176260608, 1.0)
    e:SET_FLOAT(1176261632, 1.0)
    e:SET_FLOAT(1176262656, 1.0)
    e:SPAWN_PARTICLES(20, 1, -1)

    -- id 20: subtract, writing the result back to the first register.
    e:SUB_FLOAT(1176260608, 1176260608, 0.0016666667070239782)
    e:SUB_FLOAT(1176261632, 1176261632, 0.0011111111380159855)
    e:SUB_FLOAT(1176262656, 1176262656, 0.0005555555690079927)

    -- id -1: the subroutine is over. The binary interpreter reaches this and stops; a coroutine
    -- reaches the end of its function and stops. Saying so explicitly keeps the two comparable,
    -- because the trace records the terminator as an instruction.
    e:END()
  end,
}
