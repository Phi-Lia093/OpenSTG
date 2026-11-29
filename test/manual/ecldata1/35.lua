-- Subroutine 35 of the first stage, written by hand.
--
-- The converter cannot express this one. Its control flow is three conditions deep and each level
-- jumps past the next, which the generator's block-at-a-time approach mis-nests: the block it
-- wrote stopped at the first forward jump inside it and never reached the instructions the
-- condition jumps to. Writing it out makes the shape visible.
--
-- The shape, from the file's own offsets:
--
--   +412  RAND_ADD
--   +436  JUMP_IF_NEQ difficulty, 0  -> +576   (Easy falls through, everything else jumps)
--   +464     RAND
--   +484     JUMP_IF_NEQ r, 0        -> +556   (when the draw was not zero, skip the shot)
--   +512       fire one
--   +556     JUMP                     -> +756
--   +576  JUMP_IF_NEQ difficulty, 1  -> +668   (Normal falls through, the rest jump)
--   +604     fire one
--   +648     JUMP                     -> +756
--   +668  fire two
--   +712  fire two
--   +756  SET_PRIMARY_VM_INTERRUPT
--
-- So: Easy fires one when its draw says so, Normal fires one, and Hard and Lunatic fire two -- and
-- Hard and Lunatic fire the pair whether or not the draw was zero, because the level that tests the
-- draw is only reached on Easy.

return function(e)
    e:at(0)
    e:SET_ANM(0)
    e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
    e:SET_DEATH_ANM(768)
    e:PLAY_SOUND(25)
    e:SET_ANM(11)
    e:SET_ENEMY_CAN_DIE(0)
    e:SET_CAN_BE_DAMAGED(0)
    e:SET_HAS_CONTACT_HITBOX(0)
    e:MOVE_DIR_TIME(0, 0, {r = 1176290304}, {r = 1176291328})
    e:SET_DEATH_TYPE(1)
    e:SET_DEATH_CALLBACK_SUB(37)
    e:SET_WAIT_TIMER(10029)
    e:RAND_FLOAT_ADD(1176260608, 1078530011, -1077342245)
    e:ADD_FLOAT(1176260608, {r = 1176260608}, {r = 1176290304})
    e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
    e:INIT_BULLET_CMD(1, 16, 0, 120, -1, 1007192201, -998653952)
    e:only(3).RAND_FLOAT_ADD(1176261632, 1061997773, 1045220557)
    e:only(4).RAND_FLOAT_ADD(1176261632, 1067030938, 1058642330)
    e:only(8).RAND_FLOAT_ADD(1176261632, 1067030938, 1065353216)
    e:RAND_ADD(10000, 2, 5)

    -- +436: on Easy the draw decides; on anything else this is passed over.
    if e:compare({r = 10016}, "==", 0, "JUMP_IF_NEQ", false, 0, 140) then
      e:RAND(10001, 2)
      -- +484: a zero draw means no shot at all.
      if e:compare({r = 10001}, "==", 0, "JUMP_IF_NEQ", false, 0, 72) then
        e:SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 1}, 1, 1176261632, {r = 1065353216},
                                          1176260608, {r = 1044975579}, 533)
      end
    else
      -- +576: reached only when the difficulty is not Easy.
      if e:compare({r = 10016}, "==", 1, "JUMP_IF_NEQ", false, 0, 92) then
        e:SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 1}, 1, 1176261632, {r = 1065353216},
                                          1176260608, {r = 1044975579}, 533)
      else
        e:SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 2}, 1, 1176261632, {r = 1065353216},
                                          1176260608, 1055246586, 533)
        e:SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 2}, 1, 1176261632, {r = 1065353216},
                                          1176260608, 1055246586, 533)
      end
    end

    e:SET_PRIMARY_VM_INTERRUPT(1)
    e:at(40)
    e:UNIMP()
    e:END()
end
