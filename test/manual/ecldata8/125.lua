-- Subroutine 125 of the eighth stage, written by hand.
--
-- The converter cannot finish this one, for the reason it could not finish subroutine 111: the
-- nesting it infers from the jumps is a cycle, and it expands until memory runs out.
--
-- Three counted loops, each setting a register float and calling subroutine 122 with it:
--
--   +124  SET_INT r10000, 0
--   +144  SET_INT r10012, 12
--   +164  SET_FLOAT angle, 0
--   +184  SET_INT r10001, 14
--   +204  JUMP_IF_NEQ r10000, 6 -> +252   (the sixth laser gets a different set-up)
--   +232  ...
--   +252  SET_LASER_IDX r10000
--   +268  SPAWN_LASER_PATTERN_FIXED
--   +332  ADD_FLOAT angle, angle, 0.15708   (a twelfth of a turn)
--   +356  NORMALIZE_ANGLE
--   +372  INC r10000
--   +388  DEC_JUMP r10012 -> +204          twelve lasers, a ring
--
--   +412  SET_FLOAT angle, 180.0
--   +432  SET_INT r10012, 120
--   +452  SET_FLOAT 1176298496, angle
--   +472  SET_FLOAT 1176299520, 192.0
--   +492  SET_FLOAT 1176300544, 0.2
--   +512  SUB_CALL 122
--   +528  SUB_FLOAT angle, angle, 0.2618   (a fifteenth of a turn)
--   +552  DEC_JUMP r10012 -> +452          120 of them, turning
--
--   +576  SET_INT r10012, 3000
--   +596  SET_FLOAT 1176298496, angle
--   +616  SET_FLOAT 1176299520, 192.0
--   +636  SET_FLOAT 1176300544, 0.2
--   +656  SUB_CALL 122
--   +672  DEC_JUMP r10012 -> +596          3000, at the angle it stopped at
--
--   +696  ... one more, then the tail
--   +824  JUMP -> +696 while the angle is still above 0.35

return function(e)
  e:at(0)
  e:SET_ANM(12)
  e:SET_HITBOX_SIZE(16.0, 16.0, 32.0)
  e:SET_DEATH_ANM(1023)
  e:SET_HAS_NO_COLLISION(1)
  e:OP0(0)
  e:SET_EX_INS(0, 0)
  e:PLAY_SOUND(13)
  e:SET_INT(10000, 0)
  e:SET_INT(10012, 12)
  e:SET_FLOAT(1176260608, 0.0)
  e:SET_INT(10001, 14)

  -- The ring: twelve lasers, a twelfth of a turn apart.
  repeat
    e:setClock(0)
    if e:compare({r = 10000}, "==", 6, "JUMP_IF_NEQ", false, 0, 48) then
      e:SET_INT(10001, 1)
    end
    e:SET_LASER_IDX({r = 10000})
    e:SPAWN_LASER_PATTERN_FIXED(655425540, {r = 1176260608}, 0, 1132462080, 1136656384, 1124073472,
                                1103101952, 60, 360000, 16, 60, 16, 4)
    e:ADD_FLOAT(1176260608, {r = 1176260608}, 1065749138)
    e:NORMALIZE_ANGLE(1176260608)
    e:INC(10000)
    e:jumped("DEC_JUMP", 0, 0, -184, {r = 10012})
    e:setIntRegister(10012, e:intRegister(10012) - 1)
  until e:intRegister(10012) <= 0

  e:SET_FLOAT(1176260608, 1134559232)
  e:SET_INT(10012, 120)
  repeat
    e:setClock(0)
    e:SET_FLOAT(1176298496, {r = 1176260608})
    e:SET_FLOAT(1176299520, 1128267776)
    e:SET_FLOAT(1176300544, 1012299600)
    e:SUB_CALL(126)
    e:SUB_FLOAT(1176260608, {r = 1176260608}, 1072623343)
    e:jumped("DEC_JUMP", 1, 0, -100, {r = 10012})
    e:setIntRegister(10012, e:intRegister(10012) - 1)
  until e:intRegister(10012) <= 0

  e:at(1)
  e:SET_INT(10012, 3000)
  repeat
    e:setClock(1)
    e:SET_FLOAT(1176298496, {r = 1176260608})
    e:SET_FLOAT(1176299520, 1128267776)
    e:SET_FLOAT(1176300544, 1012299600)
    e:SUB_CALL(126)
    e:jumped("DEC_JUMP", 2, 1, -76, {r = 10012})
    e:setIntRegister(10012, e:intRegister(10012) - 1)
  until e:intRegister(10012) <= 0

  -- The tail: one more at the angle the last loop stopped on, then a step down, for as long as the
  -- angle is still positive. The test is at the end, so it always runs at least once.
  e:at(2)
  repeat
    e:setClock(2)
    e:SET_FLOAT(1176298496, {r = 1176260608})
    e:SET_FLOAT(1176299520, 1128267776)
    e:SET_FLOAT(1176300544, 1012299600)
    e:SUB_CALL(126)
    e:SUB_FLOAT(1176260608, {r = 1176260608}, 1034147594)
    e:jumped("JUMP", 3, 2, -128)
  until e:compare({r = 1176260608}, "<=", 1109393408, "JUMP_IF_LEQ_FLOAT", true, 2, 52)

  e:at(103)
  e:SET_PRIMARY_VM_INTERRUPT(1)
  e:SET_EX_INS(-1, 0)
  e:at(143)
  e:UNIMP()
  e:END()
end
