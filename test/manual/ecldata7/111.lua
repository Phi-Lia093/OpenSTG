-- Subroutine 111 of the seventh stage, written by hand.
--
-- The converter cannot finish this one. Its loop body opens with a conditional jump whose block
-- ends by jumping past the else, and the else ends where the first arm jumped to -- a shape the
-- generator reads as a condition containing itself, and expands until it runs out of memory rather
-- than until it runs out of instructions.
--
-- The shape, from the offsets:
--
--   +312  JUMP_IF_NEQ r10000, 0 -> +476    a flag, set the pass before
--   +340    RAND_FLOAT_ADD
--   +364    ADD_FLOAT
--   +388    JUMP_IF_LT_FLOAT -> +456
--   +416      SET_FLOAT 560
--   +436    SET_INT r10000, 1
--   +456    JUMP -> +592
--   +476  RAND_FLOAT_ADD
--   +500  SUB_FLOAT
--   +524  JUMP_IF_GT_FLOAT -> +592
--   +552    SET_FLOAT 128
--   +572  SET_INT r10000, 0
--   +592  ... common tail ...
--   +904  JUMP -592 -> +312
--
-- Each pass takes one of two arms depending on the flag it set the pass before, and both rejoin at
-- +592. The loop has no count to run out: it repeats until the enemy is removed.

return function(e)
  e:at(0)
  e:SET_ANM(0)
  e:SET_HITBOX_SIZE(32.0, 32.0, 32.0)
  e:SET_DEATH_ANM(768)
  e:SET_ANM(128)
  e:SET_MOVE_ANM(8585344, 8454276, 130)
  e:SET_BOSS(5)
  e:SET_CAN_BE_DAMAGED(0)
  e:SET_HAS_CONTACT_HITBOX(1)
  e:SPAWN_ENEMY_REL(114, 0, 0, 0, 240, -2, 10)
  e:SET_INVINCIBILITY_TIMER(360)
  e:DISABLE_MOVEMENT_BOUNDS()
  e:SET_FLOAT(1176260608, 16.0)
  e:SET_INT(10000, 0)
  e:SET_INTERRUPT(113, 1)
  e:INIT_BULLET_CMD(0, 16, 0, 120, -1, 1020054733, -998653952)

  e:at(30)
  while true do
    e:tick()
    e:setClock(0)
    -- The flag decides which arm this pass takes.
    if e:compare({r = 10000}, "==", 0, "JUMP_IF_NEQ", false, 0, 164) then
      e:RAND_FLOAT_ADD(1176261632, 1115684864, {r = 1176275968})
      e:ADD_FLOAT(1176261632, {r = 1176261632}, 1115684864)
      if e:compare({r = 1176261632}, ">=", 1138753536, "JUMP_IF_LT_FLOAT", true, 0, 68) then
        e:SET_FLOAT(1176261632, 1138753536)
      end
      e:SET_INT(10000, 1)
    else
      e:RAND_FLOAT_ADD(1176261632, -1031798784, {r = 1176275968})
      e:SUB_FLOAT(1176261632, {r = 1176261632}, 1119879168)
      if e:compare({r = 1176261632}, "<", 1124073472, "JUMP_IF_GT_FLOAT", true, 0, 68) then
        e:SET_FLOAT(1176261632, 1124073472)
      end
      e:SET_INT(10000, 0)
    end

    -- +592: a bullet spawned ahead of the enemy at the angle just chosen.
    e:SPAWN_ENEMY_ABS(112, {r = 1176260608}, {r = 1176261632}, 0, 240, -2, 10)
    e:at(30)
    e:MOVE_POS_TIME(90, 4, {r = 1176260608}, {r = 1176261632}, 0)
    e:SUB_FLOAT(1176260608, 1136656384, {r = 1176260608})
    e:at(120)
    e:SET_INT(10001, 1)
    if e:compare({r = 10000}, "==", 1, "JUMP_IF_NEQ", false, 120, 48) then
      e:SET_INT(10001, 3)
    end
    -- One ring and two spreads, the second mirrored: the same pattern fired both ways.
    e:SPAWN_BULLET_PATTERN_RING_ABS(655425544, {r = 28}, 2, 1073741824, 1065353216, 0, 0, 514)
    e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655425544, {r = 8}, 2, 1090519040, 1065353216,
                                        1070141403, 1044975579, 0)
    e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655425544, {r = 8}, 2, 1090519040, 1065353216,
                                        -1077342245, 1044975579, 0)
    e:PLAY_SOUND(15)
    e:jumped("JUMP", 120, 0, -592)
  end
end
