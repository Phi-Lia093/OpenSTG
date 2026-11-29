-- Subroutine 36 of the first stage, written by hand.
--
-- The converter cannot express this one: it is a chain of conditions each jumping past the next,
-- and the generator's block-at-a-time approach stops at the first forward jump inside a block it is
-- writing, so everything from that jump on is wrong.
--
-- It has two halves, and both are the same shape: a draw, a test of the draw, then one of four
-- paths chosen by difficulty.
--
--   +288  RAND_ADD
--   +312  RAND  (0..1)
--   +332  JUMP_IF_NEQ draw, 0   -> +704    a draw of zero skips the whole first half
--   +360    INIT_BULLET_CMD      Easy
--   +400    JUMP_IF_NEQ difficulty, 0 -> +488
--   +428      INIT_BULLET_CMD    Easy's own
--   +468      JUMP               -> +704
--   +488    JUMP_IF_NEQ difficulty, 1 -> +576
--   +516      INIT_BULLET_CMD    Normal's
--   +556      JUMP               -> +704
--   +576    JUMP_IF_NEQ difficulty, 2 -> +664
--   +604      INIT_BULLET_CMD    Hard's
--   +644      JUMP               -> +704
--   +664    INIT_BULLET_CMD      Lunatic's
--   +704  RAND  (0..1)
--   +724  JUMP_IF_NEQ draw, 0   -> +796
--   +752    fire one             Easy
--   +796  RAND  (0..2)
--   +816  JUMP_IF_EQ  draw, 0   -> +888
--   +844    fire one             Normal
--   +888  RAND  (0..3)
--   +908  JUMP_IF_EQ  draw, 0   -> +1024
--   +936    fire two             Hard
--   +980    fire three           Lunatic
--   +1024 SET_PRIMARY_VM_INTERRUPT
--
-- The instruction that ends each difficulty's path is an unconditional jump to the end of that
-- half, which is what the `if`/`elseif`/`else` below says without the jump.

return function(e)
  e:at(0)
  e:SET_ANM(0)
  e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
  e:SET_DEATH_ANM(1023)
  e:PLAY_SOUND(25)
  e:SET_ANM(11)
  e:SET_HAS_CONTACT_HITBOX(0)
  e:SET_IS_HITTABLE(0)
  e:MOVE_DIR_TIME(0, 0, {r = 1176290304}, {r = 1176291328})
  e:SET_DEATH_TYPE(1)
  e:SET_DEATH_CALLBACK_SUB(37)
  e:SET_WAIT_TIMER(10029)
  e:SET_FLOAT(1176260608, {r = 1176292352})
  -- Three draws, one per difficulty: Easy, Normal and above, Hard and above. Only the one this
  -- difficulty belongs to is taken, so a Lunatic run draws once here and not three times -- which
  -- is what puts every later draw in step with the recording.
  e:only(3).RAND_FLOAT_ADD(1176261632, 1045220557, 1053609165)
  e:only(4).RAND_FLOAT_ADD(1176261632, 1060320051, 1056964608)
  e:only(8).RAND_FLOAT_ADD(1176261632, 1060320051, 1061997773)
  e:RAND_ADD(10000, 2, 5)

  -- The first half: the draw decides whether the enemy fires its opening shots at all. When it does
  -- not, everything up to +704 is passed over -- the difficulty branch included, which is why that
  -- branch sits inside this one.
  e:RAND(10001, 2)
  if e:compare({r = 10001}, "==", 0, "JUMP_IF_NEQ", false, 0, 372) then
    e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
    if e:compare({r = 10016}, "==", 0, "JUMP_IF_NEQ", false, 0, 88) then
      e:INIT_BULLET_CMD(1, 16, 0, 120, -1, -1129665877, 1007192201)
    elseif e:compare({r = 10016}, "==", 1, "JUMP_IF_NEQ", false, 0, 88) then
      e:INIT_BULLET_CMD(1, 16, 0, 120, -1, -1129665877, 1007192201)
    elseif e:compare({r = 10016}, "==", 2, "JUMP_IF_NEQ", false, 0, 88) then
      e:INIT_BULLET_CMD(1, 16, 0, 120, -1, -1129665877, 1007192201)
    else
      e:INIT_BULLET_CMD(1, 16, 0, 120, -1, -1127428915, -998653952)
    end
  end

  -- The second half: its own draw, then the shots. The difficulty is not tested here at all -- it
  -- is carried by each shot's own mask, so the trace shows every shot in order and each one is
  -- skipped or taken by the difficulty rather than by a branch.
  --
  -- Each shot's arguments differ: the count, the spread and the speed. They are the words from the
  -- file, given as the signed integers they are, because that is what both sides report.
  e:RAND(10001, 2)
  if e:compare({r = 10001}, "==", 0, "JUMP_IF_NEQ", false, 0, 72) then
    e:only(1).SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 1}, 1, 1176261632,
                                              {r = 1065353216}, 1176260608, 1044975579, 533)
  end
  e:RAND(10001, 3)
  if e:compare({r = 10001}, "~=", 0, "JUMP_IF_EQ", false, 0, 72) then
    e:only(2).SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 1}, 1, 1176261632,
                                              {r = 1065353216}, 1176260608, 1078530011, 533)
  end
  e:RAND(10001, 4)
  if e:compare({r = 10001}, "~=", 0, "JUMP_IF_EQ", false, 0, 116) then
    e:only(4).SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 2}, 1, 1176261632,
                                              {r = 1065353216}, 1176260608, 1019809755, 533)
    e:only(8).SPAWN_BULLET_PATTERN_SPREAD_ABS(655360003, {r = 3}, 1, 1176261632, 1056964608,
                                              1176260608, 1019809755, 533)
  end

  e:SET_PRIMARY_VM_INTERRUPT(1)
  e:at(40)
  e:UNIMP()
  e:END()
end
