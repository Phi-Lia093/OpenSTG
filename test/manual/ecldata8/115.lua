-- Subroutine 115 of the eighth stage, written by hand.
--
-- The converter cannot finish this one. It is a chain of six conditions, each of which jumps past
-- the rest to a common tail, and the generator reads that as nesting rather than as a chain: the
-- block of one contains the next, whose block contains the next, and it expands until the budget
-- runs out.
--
-- The shape is a state machine. A flag in r10000 says which arm runs this pass; each arm sets the
-- position the enemy moves to, advances the flag, and jumps to +948 where the enemy is spawned and
-- started moving:
--
--   +312  arm 0 -> +424   angle 16, spread random,   flag 1
--   +424  arm 1 -> +532   angle from a register, 560, flag 2
--   +532  arm 2 -> +640   angle from a register, 16,  flag 3
--   +640  arm 3 -> +752   angle 304, spread random,   flag 4
--   +752  arm 4 -> +860   angle from a register, 560, flag 5
--   +860  arm 5          angle from a register, 16,  flag 0
--   +948  SPAWN_ENEMY_ABS 116, then MOVE_POS_TIME
--
-- The arms wrap: the last sets the flag back to zero, so the six repeat.

return function(e)
  e:at(0)
  e:SET_ANM(0)
  e:SET_HITBOX_SIZE(32.0, 32.0, 32.0)
  e:SET_DEATH_ANM(768)
  e:SET_ANM(134)
  e:SET_MOVE_ANM(8978566, 8847498, 136)
  e:SET_BOSS(5)
  e:SET_CAN_BE_DAMAGED(0)
  e:SET_HAS_CONTACT_HITBOX(1)
  e:SPAWN_ENEMY_REL(118, 0, 0, 0, 240, -2, 10)
  e:SET_INVINCIBILITY_TIMER(360)
  e:DISABLE_MOVEMENT_BOUNDS()
  e:SET_FLOAT(1176260608, 16.0)
  e:SET_INT(10000, 0)
  e:SET_INTERRUPT(117, 1)
  e:INIT_BULLET_CMD(0, 16, 0, 120, -1, 1020054733, -998653952)

  if e:compare({r = 10000}, "==", 0, "JUMP_IF_NEQ", false, 0, 112) then
    e:SET_FLOAT(1176260608, 16.0)
    e:RAND_FLOAT_ADD(1176261632, 128.0, 160.0)
    e:SET_INT(10000, 1)
  elseif e:compare({r = 10000}, "==", 1, "JUMP_IF_NEQ", false, 0, 108) then
    e:SET_FLOAT(1176260608, {r = 1176278016})
    e:SET_FLOAT(1176261632, 560.0)
    e:SET_INT(10000, 2)
  elseif e:compare({r = 10000}, "==", 2, "JUMP_IF_NEQ", false, 0, 108) then
    e:SET_FLOAT(1176260608, {r = 1176278016})
    e:SET_FLOAT(1176261632, 16.0)
    e:SET_INT(10000, 3)
  elseif e:compare({r = 10000}, "==", 3, "JUMP_IF_NEQ", false, 0, 112) then
    e:SET_FLOAT(1176260608, 304.0)
    e:RAND_FLOAT_ADD(1176261632, 128.0, 160.0)
    e:SET_INT(10000, 4)
  elseif e:compare({r = 10000}, "==", 4, "JUMP_IF_NEQ", false, 0, 108) then
    e:SET_FLOAT(1176260608, {r = 1176278016})
    e:SET_FLOAT(1176261632, 560.0)
    e:SET_INT(10000, 5)
  elseif e:compare({r = 10000}, "==", 5, "JUMP_IF_NEQ", false, 0, 88) then
    e:SET_FLOAT(1176260608, {r = 1176278016})
    e:SET_FLOAT(1176261632, 16.0)
    e:SET_INT(10000, 0)
  end

  e:SPAWN_ENEMY_ABS(116, {r = 1176260608}, {r = 1176261632}, 0, 240, -2, 10)
  e:MOVE_POS_TIME(70, 4, {r = 1176260608}, {r = 1176261632}, 0)

  e:at(70)
  e:SET_INT(10001, 1)
  e:MOD(10003, {r = 10000}, 2)
  if e:compare({r = 10003}, "==", 1, "JUMP_IF_NEQ", false, 70, 48) then
    e:SET_INT(10001, 3)
  end
  e:SPAWN_BULLET_PATTERN_RING_ABS(655425544, {r = 20}, 2, 1073741824, 1065353216, 0, 0, 514)
  e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655425544, {r = 8}, 2, 1090519040, 1065353216,
                                      1070141403, 1044975579, 0)
  e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655425544, {r = 8}, 2, 1090519040, 1065353216,
                                      -1077342245, 1044975579, 0)
  e:PLAY_SOUND(15)
  e:jumped("JUMP", 70, 0, -948)
  e:END()
end
