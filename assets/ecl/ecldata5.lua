-- Stage 5 enemy scripts and timeline, transcribed from ecldata5.ecl.
--
-- One call per instruction, in the order the binary has them, with the arguments the
-- binary holds. A jump is Lua's own `goto` to a label named after the offset it targets;
-- a conditional jump is an instruction the game evaluates, and the `goto` it guards is the
-- one written here. Nothing is folded, merged, reordered or skipped.
--
-- `timelines` is the stage schedule the game used to read from the binary file. Each
-- row is { time, arg0, opcode, args... } with raw 32-bit argument words.
local stage = {
  timelines = {
    {
      { 500, 10, 0, 1115684864, 1124073472, 0, 80, 0, 1500 },
      { 510, 10, 0, 1117782016, 1121976320, 0, 80, 0, 1500 },
      { 520, 10, 0, 1119879168, 1120927744, 0, 80, 1, 1500 },
      { 900, 12, 0, 1134559232, 1121976320, 0, 80, 0, 1500 },
      { 910, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 920, 12, 0, 1133510656, 1117782016, 0, 80, 1, 1500 },
      { 930, 12, 0, 1132462080, 1115684864, 0, 80, 1, 1500 },
      { 1030, 10, 0, 1107296256, 1124073472, 0, 80, 2, 1500 },
      { 1040, 10, 0, 1111490560, 1121976320, 0, 80, 0, 1500 },
      { 1050, 10, 0, 1115684864, 1120927744, 0, 80, 0, 1500 },
      { 1060, 10, 0, 1117782016, 1119879168, 0, 80, 1, 1500 },
      { 1070, 10, 0, 1119879168, 1118830592, 0, 80, 1, 1500 },
      { 1270, 16, 0, 1134559232, 1119879168, 0, 80, 1, 1500 },
      { 1370, 14, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 1470, 14, 0, 1119879168, 1115684864, 0, 80, 1, 1500 },
      { 1570, 12, 0, 1134559232, 1121976320, 0, 80, 1, 1500 },
      { 1580, 12, 0, 1134034944, 1119879168, 0, 80, 1, 1500 },
      { 1590, 12, 0, 1133510656, 1117782016, 0, 80, 1, 1500 },
      { 1600, 12, 0, 1132462080, 1115684864, 0, 80, 1, 1500 },
      { 1800, 20, 0, 1134559232, 1119879168, 0, 80, 1, 1500 },
      { 1810, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 1840, 18, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 1850, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 1880, 20, 0, 1133510656, 1115684864, 0, 80, 1, 1500 },
      { 1890, 10, 0, 1119879168, 1117782016, 0, 80, 0, 1500 },
      { 1920, 18, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 1930, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 1990, 12, 0, 1134559232, 1119879168, 0, 80, 1, 1500 },
      { 2000, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 2030, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 2040, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 2070, 12, 0, 1133510656, 1115684864, 0, 80, 1, 1500 },
      { 2080, 10, 0, 1119879168, 1117782016, 0, 80, 0, 1500 },
      { 2110, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 2120, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 2180, 20, 0, 1134559232, 1119879168, 0, 80, 1, 1500 },
      { 2190, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 2220, 18, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 2230, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 2260, 16, 0, 1133510656, 1115684864, 0, 80, 1, 1500 },
      { 2270, 10, 0, 1119879168, 1117782016, 0, 80, 0, 1500 },
      { 2300, 14, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 2310, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 2610, 22, 2, 1134559232, -1048576000, 0, 160, 1, 2000 },
      { 2710, 22, 0, 1115684864, -1048576000, 0, 160, 1, 2000 },
      { 2810, 22, 2, 1134559232, -1048576000, 0, 160, 0, 2000 },
      { 2910, 22, 0, 1115684864, -1048576000, 0, 160, 0, 2000 },
      { 3010, 22, 2, 1134559232, -1048576000, 0, 160, 0, 2000 },
      { 3110, 22, 0, 1115684864, -1048576000, 0, 160, 0, 2000 },
      { 3210, 22, 2, 1133510656, -1048576000, 0, 160, 1, 2000 },
      { 3210, 22, 0, 1119879168, -1048576000, 0, 160, 1, 2000 },
      { 3510, 24, 0, 1128267776, -1048576000, 0, 160, 2, 2000 },
      { 3610, 22, 2, 1133510656, -1048576000, 0, 160, 1, 2000 },
      { 3610, 22, 0, 1119879168, -1048576000, 0, 160, 1, 2000 },
      { 3810, 12, 0, 1134559232, 1119879168, 0, 80, 1, 1500 },
      { 3820, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 3850, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 3860, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 3890, 12, 0, 1133510656, 1115684864, 0, 80, 1, 1500 },
      { 3900, 10, 0, 1119879168, 1117782016, 0, 80, 0, 1500 },
      { 3930, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 3940, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 3970, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 3980, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 4010, 10, 0, 1115684864, 1124073472, 0, 80, 1, 1500 },
      { 4020, 12, 0, 1132462080, 1115684864, 0, 80, 0, 1500 },
      { 4320, 23, 0, 1128267776, -1048576000, 0, 160, 1, 2000 },
      { 4420, 24, 0, 1132462080, -1048576000, 0, 160, 2, 2000 },
      { 4420, 24, 0, 1124073472, -1048576000, 0, 160, 2, 2000 },
      { 4820, 2, 8 },
      { 4820, 37, 0, 0, 0, 0, 1, -2, 200000 },
      { 4821, 0, 9 },
      { 4822, 0, 10, 0, 0 },
      { 4823, 0, 12 },
      { 4943, 25, 0, 1115684864, 1107296256, 0, 160, 1, 2000 },
      { 4973, 27, 0, 1119879168, 1115684864, 0, 160, 0, 2000 },
      { 5003, 25, 0, 1124073472, 1119879168, 0, 160, 1, 2000 },
      { 5033, 27, 0, 1126170624, 1124073472, 0, 160, 0, 2000 },
      { 5063, 25, 0, 1128267776, 1126170624, 0, 160, 1, 2000 },
      { 5093, 27, 0, 1130364928, 1128267776, 0, 160, 0, 2000 },
      { 5123, 25, 0, 1132462080, 1130364928, 0, 160, 1, 2000 },
      { 5153, 29, 0, 1133510656, 1132462080, 0, 160, 0, 2000 },
      { 5393, 31, 0, 1134559232, 1121976320, 0, 110, 0, 2000 },
      { 5413, 33, 0, 1133997770, 1126034441, 0, 110, 1, 2000 },
      { 5433, 31, 0, 1132960021, 1128215082, 0, 110, 0, 2000 },
      { 5453, 33, 0, 1130876048, 1129321822, 0, 110, 1, 2000 },
      { 5473, 31, 0, 1128267776, 1129316352, 0, 110, 0, 2000 },
      { 5493, 33, 0, 1126060776, 1128353064, 0, 110, 1, 2000 },
      { 5513, 31, 0, 1124560500, 1126732172, 0, 110, 0, 2000 },
      { 5533, 33, 0, 1123743259, 1124830623, 0, 110, 1, 2000 },
      { 5553, 31, 0, 1124073472, 1121976320, 0, 110, 0, 2000 },
      { 5573, 33, 0, 1124877123, 1119167411, 0, 110, 1, 2000 },
      { 5593, 31, 0, 1126043410, 1117527589, 0, 110, 0, 2000 },
      { 5613, 33, 0, 1127264594, 1117132530, 0, 110, 1, 2000 },
      { 5633, 31, 0, 1128267776, 1117782016, 0, 110, 0, 2000 },
      { 5653, 33, 0, 1128869685, 1119070046, 0, 110, 1, 2000 },
      { 5673, 31, 0, 1129009231, 1120493410, 0, 110, 0, 2000 },
      { 5693, 33, 0, 1128752155, 1121575047, 0, 110, 2, 2000 },
      { 5713, 35, 0, 1128267776, 1121976320, 0, 200, 0, 2000 },
      { 6113, 0, 8 },
      { 6114, 0, 9 },
      { 6114, 47, 0, 0, 0, 0, 1, -2, 200000 },
      { 6115, 0, 9 },
      { 6116, 0, 10, 0, 0 },
      { 6117, 0, 12 },
      { 6117, 1, 8 },
      { 6118, 0, 9 },
    },
    {
      { 1, 1, 0, 1117782016, -1040187392, 0, 80, -1, 600 },
      { 2701, 12, 0, 1134559232, 1121976320, 0, 80, 0, 1500 },
      { 2711, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 2911, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 2921, 10, 0, 1117782016, 1119879168, 0, 80, 0, 1500 },
      { 3121, 12, 0, 1134559232, 1121976320, 0, 80, 0, 1500 },
      { 3131, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 3331, 10, 0, 1115684864, 1121976320, 0, 80, 0, 1500 },
      { 3341, 10, 0, 1117782016, 1119879168, 0, 80, 0, 1500 },
      { 3541, 12, 0, 1134559232, 1121976320, 0, 80, 0, 1500 },
      { 3551, 12, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
    },
  },

  [0] = function(e)
      e:at(0)
      e:SPAWN_ITEMS({w = 10003})
      e:DIV({w = 10003}, {r = 10003}, 2)
      e:SPAWN_POINT_ITEMS({w = 10003})
      e:UNIMP()
      e:END()
  end,

  [1] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ENEMY_CAN_DIE(0)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1.0, 1.0, 1.0)
      e:SPAWN_MOVING_PARTICLES(30, 64, -1, 0, 0, 0)
      e:SET_INT({w = 10012}, 100)
      ::J188::
      e:SPAWN_MOVING_PARTICLES(30, 2, -1, 0, 0, 0)
      e:at(4)
      e:DEC_JUMP(0, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J188
      end
      e:SET_INT({w = 10012}, 1170)
      ::J268::
      e:SPAWN_MOVING_PARTICLES(30, 2, -1, 0, 0, 0)
      e:at(8)
      e:DEC_JUMP(4, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(4)
        goto J268
      end
      e:PLAY_SOUND(19)
      e:SET_INT({w = 10012}, 30)
      ::J364::
      e:SPAWN_MOVING_PARTICLES(30, 2, -1, 0, 0, 0)
      e:at(12)
      e:DEC_JUMP(8, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(8)
        goto J364
      end
      e:RUN_EX_INS(9, 0)
      e:PLAY_SOUND(32)
      e:SET_INT({w = 10012}, 100)
      ::J480::
      e:SPAWN_MOVING_PARTICLES(31, 4, -1, 0, 0, 0)
      e:at(14)
      e:DEC_JUMP(12, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(12)
        goto J480
      end
      ::J540::
      e:SPAWN_MOVING_PARTICLES(31, 4, -1, 0, 0, 0)
      e:at(18)
      e:JUMP(14, -36)
      e:setClock(14)
      goto J540
      e:END()
  end,

  [2] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, {r = 10029})
      e:PLAY_SOUND(5)
      ::J36::
      e:SPAWN_PARTICLES(33, {r = 10030}, -8355585)
      e:at(4)
      e:DEC_JUMP(0, -24, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J36
      end
      e:SUB_RET()
      e:END()
  end,

  [3] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, {r = 10029})
      e:PLAY_SOUND(5)
      ::J36::
      e:ADD_FLOAT({w = 1176274944}, {r = 1176274944}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176275968}, {r = 1176275968}, {r = 1176291328})
      e:SPAWN_PARTICLES(33, {r = 10030}, -8355585)
      e:SUB_FLOAT({w = 1176274944}, {r = 1176274944}, {r = 1176290304})
      e:SUB_FLOAT({w = 1176275968}, {r = 1176275968}, {r = 1176291328})
      e:at(4)
      e:DEC_JUMP(0, -120, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J36
      end
      e:SUB_RET()
      e:END()
  end,

  [4] = function(e)
      e:at(0)
      e:SET_ANM(31)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:SET_VM_AUTO_ROTATE(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ENEMY_CAN_DIE(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, -4, 4, 0, 0)
      e:SET_TRAIL(25, 48, 16, 1)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(5)
      e:SET_FLOAT({w = 1176260608}, 4.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176274944})
      e:RAND_SIGN_FLOAT({w = 1176262656}, 1125122048)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1125122048)
      e:INIT_INTERP({w = 1176274944}, 120, 7, 0, {r = 1176274944}, {r = 1176260608}, {r = 1176262656}, {r = 1176263680})
      e:SET_FLOAT({w = 1176260608}, 156.0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, {r = 1176260608})
      e:SET_FLOAT({w = 1176262656}, 60.0)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, -1.0)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1107296256)
      e:INIT_INTERP({w = 1176275968}, 120, 7, 0, {r = 1176275968}, {r = 1176260608}, {r = 1176262656}, {r = 1176263680})
      e:at(80)
      e:SET_PRIMARY_VM_INTERRUPT(1)
      e:at(120)
      e:UNIMP()
      e:END()
  end,

  [5] = function(e)
      e:at(0)
      e:SET_PRIMARY_VM_INTERRUPT(1)
      e:at(40)
      e:UNIMP()
      e:END()
  end,

  [6] = function(e)
      e:at(0)
      e:SET_INT({w = 10027}, 1)
      e:SPAWN_ENEMY_REL(4, 0, 0, 0, 10, -2, 0)
      e:SET_INT({w = 10027}, 0)
      e:UNIMP()
      e:END()
  end,

  [7] = function(e)
      e:at(0)
      e:SET_INT({w = 10027}, 1)
      e:SPAWN_ITEMS(4)
      e:SPAWN_POINT_ITEMS(3)
      e:SPAWN_ENEMY_REL(4, 0, 0, 0, 10, -2, 0)
      e:SET_INT({w = 10027}, 0)
      e:UNIMP()
      e:END()
  end,

  [8] = function(e)
      e:at(0)
      e:SET_INT({w = 10027}, 1)
      e:SPAWN_ITEMS(4)
      e:SPAWN_POINT_ITEMS(1)
      e:SPAWN_ENEMY_REL(4, 0, 0, 0, 10, -2, 0)
      e:SET_INT({w = 10027}, 0)
      e:UNIMP()
      e:END()
  end,

  [9] = function(e)
      e:at(0)
      e:SET_ANM(30)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_VM_AUTO_ROTATE(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_TRAIL(25, 48, 16, 1)
      e:SET_FLOAT({w = 1176260608}, -3.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176274944})
      e:RAND_SIGN_FLOAT({w = 1176262656}, 1125122048)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1125122048)
      e:INIT_INTERP({w = 1176274944}, 80, 7, 0, {r = 1176260608}, {r = 1176274944}, {r = 1176262656}, {r = 1176263680})
      e:SET_FLOAT({w = 1176260608}, 147.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176275968})
      e:SET_FLOAT({w = 1176262656}, 2.0)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, -1.0)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1107296256)
      e:INIT_INTERP({w = 1176275968}, 80, 7, 0, {r = 1176260608}, {r = 1176275968}, {r = 1176262656}, {r = 1176263680})
      e:at(80)
      e:SUB_RET()
      e:END()
  end,

  [10] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(11, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [11] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:MOVE_DIR_TIME(0, 0, 0.0, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:SET_FLOAT({w = 1176260608}, 3.1415927410125732)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 22)
      ::J260::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.04908738657832146)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 1, 1, 1071225242, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 1, 1071225242, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 7, 1, 1072902963, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 11, 1, 1074580685, 1067869798, 1176260608, {r = 1070141403}, 515)
      e:at(10)
      e:DEC_JUMP(0, -200, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [12] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(13, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [13] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:MOVE_DIR_TIME(0, 0, 3.1415927410125732, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 22)
      ::J260::
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.04908738657832146)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 1, 1, 1071225242, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 1, 1071225242, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 7, 1, 1071225242, 1065353216, 1176260608, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 11, 1, 1073741824, 1067869798, 1176260608, {r = 1070141403}, 515)
      e:at(10)
      e:DEC_JUMP(0, -200, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [14] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(15, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [15] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:MOVE_DIR_TIME(0, 0, 0.0, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:op(0x01, 'SET_INT', {w = 10012}, 4)
      e:op(0x02, 'SET_INT', {w = 10012}, 8)
      e:op(0x04, 'SET_INT', {w = 10012}, 12)
      e:op(0x08, 'SET_INT', {w = 10012}, 16)
      e:SET_FLOAT({w = 1176260608}, 0.800000011920929)
      ::J264::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393217, 5, 1, 1176260608, {r = 1065353216}, 1176281088, {r = 1060288706}, 514)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.4749999940395355)
      e:at(4)
      e:DEC_JUMP(0, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J264
      end
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [16] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(17, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [17] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:MOVE_DIR_TIME(0, 0, 3.1415927410125732, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:op(0x01, 'SET_INT', {w = 10012}, 4)
      e:op(0x02, 'SET_INT', {w = 10012}, 8)
      e:op(0x04, 'SET_INT', {w = 10012}, 12)
      e:op(0x08, 'SET_INT', {w = 10012}, 16)
      e:SET_FLOAT({w = 1176260608}, 0.800000011920929)
      ::J264::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393217, 5, 1, 1176260608, {r = 1065353216}, 1176281088, {r = 1059117436}, 514)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.4749999940395355)
      e:at(4)
      e:DEC_JUMP(0, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J264
      end
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [18] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(19, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [19] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(30)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:MOVE_DIR_TIME(0, 0, 0.0, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:op(0x01, 'SET_INT', {w = 10012}, 4)
      e:op(0x02, 'SET_INT', {w = 10012}, 8)
      e:op(0x04, 'SET_INT', {w = 10012}, 10)
      e:op(0x08, 'SET_INT', {w = 10012}, 12)
      e:SET_FLOAT({w = 1176260608}, 0.800000011920929)
      ::J280::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393217, 5, 1, 1176260608, {r = 1065353216}, 1176281088, {r = 1055246586}, 514)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.375)
      e:at(4)
      e:DEC_JUMP(0, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J280
      end
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [20] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(21, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [21] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(30)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:MOVE_DIR_TIME(0, 0, 3.1415927410125732, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:op(0x01, 'SET_INT', {w = 10012}, 4)
      e:op(0x02, 'SET_INT', {w = 10012}, 8)
      e:op(0x04, 'SET_INT', {w = 10012}, 10)
      e:op(0x08, 'SET_INT', {w = 10012}, 12)
      e:SET_FLOAT({w = 1176260608}, 0.800000011920929)
      ::J280::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393217, 5, 1, 1176260608, {r = 1065353216}, 1176281088, {r = 1055246586}, 514)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.375)
      e:at(4)
      e:DEC_JUMP(0, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J280
      end
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [22] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_SUB_ANM(0, 32)
      e:SET_INVINCIBILITY_TIMER(30)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(7)
      e:MOVE_DIR_TIME(60, 4, 1.5707963705062866, 2.0)
      e:at(60)
      e:SET_FLOAT({w = 1176260608}, {r = 1176281088})
      e:op(0x0e, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1075419546, 1065353216, 1176260608, {r = 0}, 514)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, 999225909)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.7853981852531433)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1073741824, 1065353216, 1176260608, {r = -1094119461}, 546)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1075419546, 1065353216, 1176260608, {r = -1094119461}, 546)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1077097267, 1065353216, 1176260608, {r = -1094119461}, 546)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1077936128, 1065353216, 1176260608, {r = -1094119461}, 546)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, -1148257739)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 1.5707963705062866)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1073741824, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1075419546, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1077097267, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131075, 3, 3, 1077936128, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:at(120)
      e:MOVE_DIR_TIME(0, 0, 0.0, 2.0)
      e:at(3120)
      e:UNIMP()
      e:END()
  end,

  [23] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_SUB_ANM(0, 32)
      e:op(0x01, 'SET_INVINCIBILITY_TIMER', 30)
      e:op(0x0e, 'SET_INVINCIBILITY_TIMER', 40)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(7)
      e:MOVE_DIR_TIME(60, 4, 1.5707963705062866, 2.0)
      e:at(60)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 3, 5, 1075419546, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 5, 5, 1075419546, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 5, 5, 1077936128, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, 1012299600)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.7853981852531433)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131078, 3, 5, 1077097267, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, -1135184048)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131078, 3, 5, 1077097267, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 514)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, 1020688208)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 546)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, -1126795440)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 3.1415927410125732)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 546)
      e:at(120)
      e:MOVE_DIR_TIME(0, 0, 1.5707963705062866, 2.0)
      e:at(3120)
      e:UNIMP()
      e:END()
  end,

  [24] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_SUB_ANM(0, 32)
      e:SET_INVINCIBILITY_TIMER(30)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(7)
      e:MOVE_DIR_TIME(60, 4, 1.5707963705062866, 2.0)
      e:at(60)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 3, 5, 1075419546, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 5, 5, 1075419546, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 5, 5, 1077936128, 1065353216, 1176260608, {r = 1053364187}, 514)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, 1012299600)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.7853981852531433)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131078, 3, 5, 1077097267, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, -1135184048)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131078, 3, 5, 1077097267, 1065353216, 1176260608, {r = 1053364187}, 546)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 514)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, 1020688208)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 1.5707963705062866)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 546)
      e:INIT_BULLET_CMD(0, 32, 0, 60, -1, 0, -1126795440)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 3.1415927410125732)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(917510, 3, 4, 1075419546, 1065353216, 1176260608, {r = 1061752795}, 546)
      e:at(120)
      e:MOVE_DIR_TIME(0, 0, 1.5707963705062866, 2.0)
      e:at(3120)
      e:UNIMP()
      e:END()
  end,

  [25] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(26, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [26] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(20)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 32)
      ::J216::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131073, 1, 1, 2.799999952316284, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131073, 1, 3, 3.200000047683716, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131073, 2, 3, 3.5, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131073, 3, 4, 4.199999809265137, 1.0, 0.0, 0.07853981852531433, 515)
      e:at(4)
      e:DEC_JUMP(0, -328, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J216
      end
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [27] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(28, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [28] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(20)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 32)
      ::J216::
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393217, 1, 1, 2.799999952316284, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393217, 1, 3, 3.200000047683716, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393217, 2, 3, 3.5, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393217, 3, 4, 4.199999809265137, 1.0, 0.0, 0.07853981852531433, 515)
      e:at(4)
      e:DEC_JUMP(0, -328, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J216
      end
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [29] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(30, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [30] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:SET_FLOAT({w = 1176260608}, -1.5707963705062866)
      e:SET_FLOAT({w = 1176265728}, -1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 16)
      ::J236::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 1, 1, 1.2000000476837158, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 1, 3, 1.600000023841858, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 2, 3, 2.0, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 3, 4, 2.0, 1.0, 0.0, 0.07853981852531433, 515)
      e:at(2)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176265728})
      e:SIN({w = 1176261632}, {r = 1176265728})
      e:COS({w = 1176262656}, {r = 1176265728})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 1, 1, 1.2000000476837158, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 1, 3, 1.600000023841858, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 2, 3, 2.0, 1.0, 0.0, 0.07853981852531433, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 524289, 3, 4, 2.0, 1.0, 0.0, 0.07853981852531433, 515)
      e:at(4)
      e:DEC_JUMP(0, -656, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J236
      end
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3004)
      e:UNIMP()
      e:END()
  end,

  [31] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(32, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [32] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(4)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 32)
      ::J216::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 1, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 2, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 3, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 131078, 4, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:at(1)
      e:DEC_JUMP(0, -328, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J216
      end
      e:at(61)
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3061)
      e:UNIMP()
      e:END()
  end,

  [33] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(34, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [34] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(4)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(6)
      e:SET_FLOAT({w = 1176260608}, 1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 32)
      ::J216::
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1107296256)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393222, 1, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393222, 2, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393222, 3, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393222, 4, 1, 1067030938, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:at(1)
      e:DEC_JUMP(0, -328, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J216
      end
      e:at(61)
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3061)
      e:UNIMP()
      e:END()
  end,

  [35] = function(e)
      e:at(0)
      e:SUB_CALL(9)
      e:SPAWN_ENEMY_REL(36, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [36] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(8)
      e:SET_FLOAT({w = 1176260608}, -1.5707963705062866)
      e:SET_FLOAT({w = 1176265728}, -1.5707963705062866)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 16)
      ::J236::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SIN({w = 1176261632}, {r = 1176260608})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1115684864)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1115684864)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131075, 4, 1, 1065353216, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:at(1)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176265728})
      e:SIN({w = 1176261632}, {r = 1176265728})
      e:COS({w = 1176262656}, {r = 1176265728})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1115684864)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, 1115684864)
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393219, 4, 1, 1065353216, 1065353216, 1176260608, {r = 1061752795}, 517)
      e:at(2)
      e:DEC_JUMP(0, -392, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J236
      end
      e:at(122)
      e:MOVE_DIR_TIME(0, 0, -1.5707963705062866, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:at(3122)
      e:UNIMP()
      e:END()
  end,

  [37] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(48.0, 64.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(128)
      e:SET_MOVE_ANM(8585344, 8454276, 130)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_DEATH_TYPE(1)
      e:SET_BOSS(0)
      e:SET_NUM_BOSS_LIFE_MARKERS(0)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(45)
      e:SET_TIMER_CALLBACK_THRESHOLD(18000)
      e:SET_TIMER_CALLBACK_SUB(46)
      e:SET_POS(-1040187392, 1107296256, 0)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1124073472, 0)
      e:SET_INTERRUPT(38, 0)
      e:at(280)
      e:SET_ANM(135)
      ::J332::
      e:at(10280)
      e:JUMP(280, 0)
      e:setClock(280)
      goto J332
      e:at(10340)
      e:UNIMP()
      e:END()
  end,

  [38] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:SET_INVINCIBILITY_TIMER(60)
      e:SET_LIFE(15000)
      e:SET_BOSS_HEALTH(0, 0, 1500, 16752800)
      e:SET_LIFE_CALLBACK(0, 1500, 42)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(45)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(46)
      e:SPAWN_EFFECT(6, 1050253722, 1060320051, 1050253722, 1124073472)
      e:at(10)
      e:SPAWN_EFFECT(6, -1097229926, 1060320051, 1050253722, 1124073472)
      e:at(20)
      e:SPAWN_EFFECT(6, 1050253722, 1060320051, -1097229926, 1124073472)
      e:at(30)
      e:SPAWN_EFFECT(6, -1097229926, -1087163597, -1097229926, 1119879168)
      e:at(40)
      e:SPAWN_EFFECT(6, 1050253722, -1087163597, -1097229926, 1119879168)
      e:at(50)
      e:SPAWN_EFFECT(6, -1097229926, -1087163597, 1050253722, 1119879168)
      e:at(60)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      e:SET_INT({w = 10015}, 0)
      ::J420::
      e:SET_FLOAT({w = 1176298496}, 128.0)
      e:SET_INT({w = 10037}, 8)
      e:SET_INT({w = 10038}, 13)
      e:SUB_CALL(39)
      e:at(160)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(220)
      e:SET_FLOAT({w = 1176298496}, 160.0)
      e:SET_INT({w = 10037}, 11)
      e:SET_INT({w = 10038}, 14)
      e:SUB_CALL(39)
      e:at(310)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(370)
      e:SUB_CALL(40)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(50, 4, {r = 1176260608}, 2.5)
      e:at(420)
      e:SUB_CALL(41)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(30, 4, {r = 1176260608}, 2.5)
      e:at(450)
      e:SUB_CALL(40)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(10, 4, {r = 1176260608}, 2.5)
      e:at(460)
      e:SUB_CALL(41)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:INC({w = 10015})
      e:at(560)
      e:JUMP(60, -544)
      e:setClock(60)
      goto J420
      e:END()
  end,

  [39] = function(e)
      e:at(0)
      e:SET_ANM(135)
      e:SET_INT({w = 10012}, 16)
      e:SET_FLOAT({w = 1176260608}, {r = 1176281088})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176260608}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:SIN({w = 1176263680}, {r = 1176260608})
      e:SUB_FLOAT({w = 1176261632}, 0.0, {r = 1176263680})
      e:INIT_BULLET_CMD(0, 8192, 0, 160, -1, -1082130432, -1082130432)
      e:SET_FLOAT({w = 1176266752}, {r = 1176290304})
      e:SET_FLOAT({w = 1176267776}, 0.0)
      e:DIV_FLOAT({w = 1176292352}, {r = 1176290304}, 1098907648)
      e:SET_INT({w = 10000}, 1)
      ::J284::
      e:MUL_FLOAT({w = 1176264704}, {r = 1176266752}, {r = 1176262656})
      e:MUL_FLOAT({w = 1176265728}, {r = 1176266752}, {r = 1176263680})
      e:SUB_FLOAT({w = 1176266752}, {r = 1176266752}, {r = 1176292352})
      e:SIN({w = 1176293376}, {r = 1176267776})
      e:MUL_FLOAT({w = 1176293376}, {r = 1176293376}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176267776}, {r = 1176267776}, 0.09817477315664291)
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176261632})
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, {r = 1176291328})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176262656})
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, {r = 1176291328})
      e:SET_SHOOT_OFFSET({w = 1176264704}, {r = 1176265728}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1065353216, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1067030938, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1067869798, 1065353216, 1176260608, {r = 1046857978}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1043511490}, 8706)
      e:at(3)
      e:MUL_FLOAT({w = 1176264704}, {r = 1176266752}, {r = 1176262656})
      e:MUL_FLOAT({w = 1176265728}, {r = 1176266752}, {r = 1176263680})
      e:SUB_FLOAT({w = 1176266752}, {r = 1176266752}, {r = 1176292352})
      e:SIN({w = 1176293376}, {r = 1176267776})
      e:SUB_FLOAT({w = 1176293376}, 0.0, {r = 1176293376})
      e:MUL_FLOAT({w = 1176293376}, {r = 1176293376}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176267776}, {r = 1176267776}, 0.09817477315664291)
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176261632})
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, {r = 1176291328})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176262656})
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, {r = 1176291328})
      e:SET_SHOOT_OFFSET({w = 1176264704}, {r = 1176265728}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1065353216, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1067030938, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1067869798, 1065353216, 1176260608, {r = 1046857978}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1043511490}, 8706)
      e:JUMP_IF_GEQ({r = 10000}, 12, 3, 124)
      if e:took_jump() then
        e:setClock(3)
        goto J1304
      end
      e:op(0x01, 'ADD', {w = 10000}, {r = 10000}, 1)
      e:op(0x02, 'ADD', {w = 10000}, {r = 10000}, 3)
      e:op(0x04, 'ADD', {w = 10000}, {r = 10000}, 3)
      e:op(0x08, 'ADD', {w = 10000}, {r = 10000}, 3)
      ::J1304::
      e:at(6)
      e:DEC_JUMP(0, -1020, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J284
      end
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [40] = function(e)
      e:at(0)
      e:SET_ANM(135)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 32)
      e:SUB_CALL(2)
      e:SET_ANM(136)
      e:PLAY_SOUND(2)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, 1136132096)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1124073472, -1031798784)
      e:DIV_FLOAT({w = 1176263680}, {r = 1176262656}, 1090519040)
      ::J196::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 1, 2, 3.5, 1.5, 0.0, 0.39269909262657166, 520)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 1, 4, 3.5, 1.0, 0.0, 0.39269909262657166, 520)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 1, 4, 4.0, 1.0, 0.0, 0.39269909262657166, 520)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 1, 4, 5.0, 1.0, 0.0, 0.39269909262657166, 520)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176263680})
      e:at(2)
      e:DEC_JUMP(0, -272, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J196
      end
      e:at(3)
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [41] = function(e)
      e:at(0)
      e:SET_ANM(133)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 32)
      e:SUB_CALL(2)
      e:SET_ANM(134)
      e:PLAY_SOUND(2)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, -1048576000)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1124073472, -1031798784)
      e:DIV_FLOAT({w = 1176263680}, {r = 1176262656}, 1090519040)
      ::J196::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 2, 2, 3.5, 1.5, 0.0, 0.5235987901687622, 520)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 2, 4, 3.5, 1.0, 0.0, 0.5235987901687622, 520)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 2, 4, 4.0, 1.0, 0.0, 0.5235987901687622, 520)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 2, 4, 5.0, 1.0, 0.0, 0.5235987901687622, 520)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176263680})
      e:at(2)
      e:DEC_JUMP(0, -272, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J196
      end
      e:at(3)
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [42] = function(e)
      e:at(0)
      e:op(0x03, 'SET_FLOAT', {w = 1176290304}, 64.0)
      e:op(0x0c, 'SET_FLOAT', {w = 1176290304}, 320.0)
      e:op(0x03, 'SET_FLOAT', {w = 1176291328}, 128.0)
      e:op(0x04, 'SET_FLOAT', {w = 1176291328}, 192.0)
      e:op(0x08, 'SET_FLOAT', {w = 1176291328}, 256.0)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J440
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3000)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4456448, -115219907, -550813914, 473550397, -115259869, -868719064, -2020941254, -740701201, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 956)
      e:setClock(480)
      goto J1376
      ::J440::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J768
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3000)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4521984, -115219907, -550813914, 473550397, -115259869, -868719064, -601103814, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 628)
      e:setClock(480)
      goto J1376
      ::J768::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1096
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3000)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4587520, -115259869, -550813914, -115259869, 976950073, -601150428, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 300)
      e:setClock(480)
      goto J1376
      ::J1096::
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3000)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4653056, 237192739, -550813914, -115259869, 237237797, 1530881576, -601159640, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1376::
      e:SET_TIMER_CALLBACK_SUB(46)
      e:SET_ANM(128)
      ::J1408::
      e:op(0x03, 'SET_FLOAT', {w = 1176298496}, 320.0)
      e:op(0x03, 'SET_FLOAT', {w = 1176299520}, {r = 1176275968})
      e:op(0x03, 'SUB_CALL', 43)
      e:op(0x0c, 'SET_FLOAT', {w = 1176298496}, 64.0)
      e:op(0x0c, 'SET_FLOAT', {w = 1176299520}, {r = 1176275968})
      e:op(0x0c, 'SUB_CALL', 44)
      e:op(0x03, 'SET_WAIT_TIMER', 90)
      e:op(0x03, 'SET_FLOAT', {w = 1176298496}, 64.0)
      e:op(0x03, 'SET_FLOAT', {w = 1176299520}, {r = 1176275968})
      e:op(0x03, 'SUB_CALL', 44)
      e:op(0x0c, 'SET_FLOAT', {w = 1176298496}, 320.0)
      e:op(0x0c, 'SET_FLOAT', {w = 1176299520}, {r = 1176275968})
      e:op(0x0c, 'SUB_CALL', 43)
      e:op(0x03, 'SET_WAIT_TIMER', 90)
      e:JUMP(480, -256)
      e:setClock(480)
      goto J1408
      e:END()
  end,

  [43] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 4)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_ANM(137)
      e:at(20)
      e:SET_ANM(133)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(134)
      e:RUN_EX_INS(11, 0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, 7.0)
      e:SPAWN_ENEMY_ABS(61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:at(80)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, -1048576000)
      e:INIT_BULLET_CMD(0, 8192, 0, 160, -1, -1082130432, -1082130432)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 68)
      if e:took_jump() then
        e:setClock(80)
        goto J436
      end
      e:INIT_BULLET_CMD(2, 32, 0, 90, -1, 1020054733, 0)
      ::J436::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, 0, 0)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 88)
      if e:took_jump() then
        e:setClock(80)
        goto J572
      end
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, -1138501878, 1029076816)
      e:JUMP(80, 84)
      e:setClock(80)
      goto J636
      ::J572::
      e:DIV_FLOAT({w = 1176267776}, {r = 1176317952}, 1142292480)
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, 1014350479, {r = 1176267776})
      ::J636::
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 12, 1, 1069547520, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1069547520, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1056964608, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1056964608, 1065353216, 1176317952, {r = 1053364187}, 8724)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 88)
      if e:took_jump() then
        e:setClock(80)
        goto J900
      end
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, -1138501878, -1118406832)
      e:JUMP(80, 84)
      e:setClock(80)
      goto J964
      ::J900::
      e:DIV_FLOAT({w = 1176267776}, {r = 1176317952}, 1142292480)
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, 1014350479, {r = 1176267776})
      ::J964::
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 10, 1, 1063675494, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1063675494, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1050253722, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 12, 1, 1050253722, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:at(82)
      e:DEC_JUMP(80, -728, {r = 10012})
      if e:took_jump() then
        e:setClock(80)
        goto J436
      end
      e:SUB_RET()
      e:END()
  end,

  [44] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 4)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_ANM(139)
      e:at(20)
      e:SET_ANM(135)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(136)
      e:RUN_EX_INS(11, 0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, 7.0)
      e:SPAWN_ENEMY_ABS(61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:at(80)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, 1136132096)
      e:INIT_BULLET_CMD(0, 8192, 0, 160, -1, -1082130432, -1082130432)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 68)
      if e:took_jump() then
        e:setClock(80)
        goto J436
      end
      e:INIT_BULLET_CMD(2, 32, 0, 90, -1, 1020054733, 0)
      ::J436::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, 0, 0)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 88)
      if e:took_jump() then
        e:setClock(80)
        goto J572
      end
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, -1138501878, 1029076816)
      e:JUMP(80, 84)
      e:setClock(80)
      goto J636
      ::J572::
      e:DIV_FLOAT({w = 1176267776}, {r = 1176317952}, 1142292480)
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, 1014350479, {r = 1176267776})
      ::J636::
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 8, 1, 1069547520, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 10, 1, 1069547520, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1056964608, 1065353216, 1176317952, {r = 1053364187}, 8740)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1056964608, 1065353216, 1176317952, {r = 1053364187}, 8724)
      e:JUMP_IF_GEQ({r = 10016}, 2, 80, 88)
      if e:took_jump() then
        e:setClock(80)
        goto J900
      end
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, -1138501878, -1118406832)
      e:JUMP(80, 84)
      e:setClock(80)
      goto J964
      ::J900::
      e:DIV_FLOAT({w = 1176267776}, {r = 1176317952}, 1142292480)
      e:INIT_BULLET_CMD(1, 32, 1, 90, -1, 1014350479, {r = 1176267776})
      ::J964::
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 10, 1, 1063675494, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 14, 1, 1063675494, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 18, 1, 1050253722, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 12, 1, 1050253722, 1065353216, 1176317952, {r = 1053364187}, 8738)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:at(82)
      e:DEC_JUMP(80, -728, {r = 10012})
      if e:took_jump() then
        e:setClock(80)
        goto J436
      end
      e:SUB_RET()
      e:END()
  end,

  [45] = function(e)
      e:at(0)
      e:RUN_EX_INS(11, 0)
      e:END_SPELLCARD()
      e:REMOVE_ALL_ENEMIES()
      e:SPAWN_ITEMS(7)
      e:SPAWN_POINT_ITEMS(7)
      e:SPAWN_ITEM(5)
      e:SET_BOSS(-1)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:PLAY_SOUND(18)
      e:MOVE_POS_TIME(60, 4, -1023410176, 1107296256, 0)
      e:at(60)
      e:UNIMP()
      e:END()
  end,

  [46] = function(e)
      e:at(0)
      e:RUN_EX_INS(11, 0)
      e:END_SPELLCARD()
      e:REMOVE_ALL_ENEMIES()
      e:DISABLE_MOVEMENT_BOUNDS()
      e:MOVE_POS_TIME(60, 4, -1023410176, 1107296256, 0)
      e:at(60)
      e:UNIMP()
      e:END()
  end,

  [47] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(48.0, 64.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(128)
      e:SET_MOVE_ANM(8585344, 8454276, 130)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_DEATH_TYPE(1)
      e:SET_BOSS(0)
      e:SET_NUM_BOSS_LIFE_MARKERS(0)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(48)
      e:SET_TIMER_CALLBACK_THRESHOLD(18000)
      e:SET_TIMER_CALLBACK_SUB(48)
      e:SET_POS(-1040187392, 1107296256, 0)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:SET_INTERRUPT(48, 0)
      e:at(280)
      e:SET_ANM(135)
      ::J332::
      e:at(10280)
      e:JUMP(280, 0)
      e:setClock(280)
      goto J332
      e:at(10340)
      e:UNIMP()
      e:END()
  end,

  [48] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:RUN_EX_INS(11, 0)
      e:END_SPELLCARD()
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_LIFE(19000)
      e:SET_NUM_BOSS_LIFE_MARKERS(2)
      e:SET_LIFE_CALLBACK(0, 2000, 57)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(52)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(57)
      e:SPAWN_EFFECT(6, 1050253722, 1060320051, 1050253722, 1124073472)
      e:at(10)
      e:SPAWN_EFFECT(6, -1097229926, 1060320051, 1050253722, 1124073472)
      e:at(20)
      e:SPAWN_EFFECT(6, 1050253722, 1060320051, -1097229926, 1124073472)
      e:at(30)
      e:SPAWN_EFFECT(6, -1097229926, -1087163597, -1097229926, 1119879168)
      e:at(40)
      e:SPAWN_EFFECT(6, 1050253722, -1087163597, -1097229926, 1119879168)
      e:at(50)
      e:SPAWN_EFFECT(6, -1097229926, -1087163597, 1050253722, 1119879168)
      e:at(60)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      ::J484::
      e:SET_INT({w = 10015}, 0)
      e:op(0x01, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x01, 'SET_INT', {w = 10037}, 8)
      e:op(0x01, 'SET_INT', {w = 10038}, 13)
      e:op(0x01, 'SET_INT', {w = 10039}, 6)
      e:op(0x01, 'SUB_CALL', 49)
      e:op(0x02, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x02, 'SET_INT', {w = 10037}, 8)
      e:op(0x02, 'SET_INT', {w = 10038}, 13)
      e:op(0x02, 'SET_INT', {w = 10039}, 8)
      e:op(0x02, 'SUB_CALL', 49)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x04, 'SET_INT', {w = 10037}, 8)
      e:op(0x04, 'SET_INT', {w = 10038}, 13)
      e:op(0x04, 'SET_INT', {w = 10039}, 12)
      e:op(0x04, 'SUB_CALL', 49)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x08, 'SET_INT', {w = 10037}, 8)
      e:op(0x08, 'SET_INT', {w = 10038}, 13)
      e:op(0x08, 'SET_INT', {w = 10039}, 15)
      e:op(0x08, 'SUB_CALL', 49)
      e:at(160)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:SET_INT({w = 10015}, 1)
      e:at(220)
      e:op(0x01, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x01, 'SET_INT', {w = 10037}, 10)
      e:op(0x01, 'SET_INT', {w = 10038}, 14)
      e:op(0x01, 'SET_INT', {w = 10039}, 8)
      e:op(0x01, 'SUB_CALL', 49)
      e:op(0x02, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x02, 'SET_INT', {w = 10037}, 10)
      e:op(0x02, 'SET_INT', {w = 10038}, 14)
      e:op(0x02, 'SET_INT', {w = 10039}, 10)
      e:op(0x02, 'SUB_CALL', 49)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x04, 'SET_INT', {w = 10037}, 10)
      e:op(0x04, 'SET_INT', {w = 10038}, 14)
      e:op(0x04, 'SET_INT', {w = 10039}, 14)
      e:op(0x04, 'SUB_CALL', 49)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 96.0)
      e:op(0x08, 'SET_INT', {w = 10037}, 10)
      e:op(0x08, 'SET_INT', {w = 10038}, 14)
      e:op(0x08, 'SET_INT', {w = 10039}, 18)
      e:op(0x08, 'SUB_CALL', 49)
      e:at(310)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(370)
      e:SUB_CALL(50)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(50, 4, {r = 1176260608}, 2.5)
      e:at(420)
      e:SUB_CALL(51)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(30, 4, {r = 1176260608}, 2.5)
      e:at(450)
      e:SUB_CALL(50)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(10, 4, {r = 1176260608}, 2.5)
      e:at(460)
      e:SUB_CALL(51)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:INC({w = 10015})
      e:at(560)
      e:JUMP(60, -1200)
      e:setClock(60)
      goto J484
      e:END()
  end,

  [49] = function(e)
      e:at(0)
      e:SET_ANM(135)
      e:SET_INT({w = 10012}, 32)
      e:SET_FLOAT({w = 1176260608}, {r = 1176281088})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176260608}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:COS({w = 1176262656}, {r = 1176260608})
      e:SIN({w = 1176263680}, {r = 1176260608})
      e:SUB_FLOAT({w = 1176261632}, 0.0, {r = 1176263680})
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1068708659)
      e:INIT_BULLET_CMD(0, 8192, 0, 160, -1, -1082130432, -1082130432)
      e:DIV_FLOAT({w = 1176292352}, {r = 1176290304}, 1098907648)
      e:DIV_FLOAT({w = 1176267776}, {r = 1176290304}, 1073741824)
      e:ADD_FLOAT({w = 1176266752}, {r = 1176290304}, {r = 1176267776})
      e:SET_FLOAT({w = 1176267776}, 0.0)
      e:SET_INT({w = 10000}, 1)
      ::J336::
      e:MUL_FLOAT({w = 1176264704}, {r = 1176266752}, {r = 1176262656})
      e:MUL_FLOAT({w = 1176265728}, {r = 1176266752}, {r = 1176263680})
      e:SUB_FLOAT({w = 1176266752}, {r = 1176266752}, {r = 1176292352})
      e:SIN({w = 1176293376}, {r = 1176267776})
      e:MUL_FLOAT({w = 1176293376}, {r = 1176293376}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176267776}, {r = 1176267776}, 0.09817477315664291)
      e:NORMALIZE_ANGLE({w = 1176267776})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176261632})
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, {r = 1176291328})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176262656})
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, {r = 1176291328})
      e:SET_SHOOT_OFFSET({w = 1176264704}, {r = 1176265728}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1059117436}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1051900098}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1048971922}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1070386381, 1065353216, 1176260608, {r = 1045854032}, 8706)
      e:JUMP_IF_NEQ({r = 10015}, 0, 0, 44)
      if e:took_jump() then
        e:setClock(0)
        goto J832
      end
      e:SET_WAIT_TIMER(2)
      ::J832::
      e:at(3)
      e:MUL_FLOAT({w = 1176264704}, {r = 1176266752}, {r = 1176262656})
      e:MUL_FLOAT({w = 1176265728}, {r = 1176266752}, {r = 1176263680})
      e:SUB_FLOAT({w = 1176266752}, {r = 1176266752}, {r = 1176292352})
      e:SIN({w = 1176293376}, {r = 1176267776})
      e:SUB_FLOAT({w = 1176293376}, 0.0, {r = 1176293376})
      e:MUL_FLOAT({w = 1176293376}, {r = 1176293376}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176267776}, {r = 1176267776}, 0.09817477315664291)
      e:NORMALIZE_ANGLE({w = 1176267776})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176261632})
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, {r = 1176291328})
      e:MUL_FLOAT({w = 1176291328}, {r = 1176293376}, {r = 1176262656})
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, {r = 1176291328})
      e:SET_SHOOT_OFFSET({w = 1176264704}, {r = 1176265728}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1059117436}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1051900098}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1068708659, 1065353216, 1176260608, {r = 1048971922}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1070386381, 1065353216, 1176260608, {r = 1045854032}, 8706)
      e:JUMP_IF_NEQ({r = 10015}, 0, 3, 44)
      if e:took_jump() then
        e:setClock(3)
        goto J1352
      end
      e:SET_WAIT_TIMER(2)
      ::J1352::
      e:JUMP_IF_GEQ({r = 10000}, {r = 10031}, 3, 52)
      if e:took_jump() then
        e:setClock(3)
        goto J1404
      end
      e:ADD({w = 10000}, {r = 10000}, 1)
      ::J1404::
      e:at(6)
      e:DEC_JUMP(0, -1068, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J336
      end
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [50] = function(e)
      e:at(0)
      e:SET_ANM(135)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 32)
      e:SUB_CALL(2)
      e:SET_ANM(136)
      e:PLAY_SOUND(2)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, 1136132096)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1124073472, -1031798784)
      e:DIV_FLOAT({w = 1176263680}, {r = 1176262656}, 1090519040)
      ::J196::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 3, 4, 3.0, 1.0, 0.0, 0.5235987901687622, 516)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 3, 4, 3.5, 1.0, 0.0, 0.5235987901687622, 516)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 3, 4, 4.5, 1.0, 0.0, 0.39269909262657166, 516)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 393222, 3, 4, 5.199999809265137, 1.0, 0.0, 0.3141592741012573, 516)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176263680})
      e:at(2)
      e:DEC_JUMP(0, -272, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J196
      end
      e:at(3)
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [51] = function(e)
      e:at(0)
      e:SET_ANM(133)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 32)
      e:SUB_CALL(2)
      e:SET_ANM(134)
      e:PLAY_SOUND(2)
      e:SET_INT({w = 10012}, 16)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1107296256, -1048576000)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1124073472, -1031798784)
      e:DIV_FLOAT({w = 1176263680}, {r = 1176262656}, 1090519040)
      ::J196::
      e:SUB_FLOAT({w = 1176261632}, {r = 1176260608}, {r = 1176274944})
      e:SET_SHOOT_OFFSET({w = 1176261632}, {r = 1176262656}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 4, 4, 3.0, 1.0, 0.0, 0.5235987901687622, 516)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 4, 4, 3.5, 1.0, 0.0, 0.5235987901687622, 516)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 4, 4, 4.5, 1.0, 0.0, 0.39269909262657166, 516)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 131078, 4, 4, 5.199999809265137, 1.0, 0.0, 0.3141592741012573, 516)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 24.0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176263680})
      e:at(2)
      e:DEC_JUMP(0, -272, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J196
      end
      e:at(3)
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [52] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:RUN_EX_INS(11, 0)
      e:END_SPELLCARD()
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_LIFE(15000)
      e:SET_NUM_BOSS_LIFE_MARKERS(1)
      e:SET_LIFE_CALLBACK_THRESHOLD(2000)
      e:op(0x03, 'SET_LIFE_CALLBACK_SUB', 66)
      e:op(0x0c, 'SET_LIFE_CALLBACK_SUB', 62)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(55)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:op(0x03, 'SET_TIMER_CALLBACK_SUB', 66)
      e:op(0x0c, 'SET_TIMER_CALLBACK_SUB', 62)
      e:SPAWN_ITEMS(7)
      e:SPAWN_POINT_ITEMS(7)
      e:at(40)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:JUMP_IF_GEQ_FLOAT({r = 1176274944}, 192.0, 40, 80)
      if e:took_jump() then
        e:setClock(40)
        goto J464
      end
      e:MOVE_POS_TIME(40, 4, 1124073472, 1119879168, 0)
      e:JUMP(40, 52)
      e:setClock(40)
      goto J496
      ::J464::
      e:MOVE_POS_TIME(40, 4, 1132462080, 1119879168, 0)
      ::J496::
      e:at(100)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      e:SET_INT({w = 10015}, 0)
      ::J544::
      e:SET_INT({w = 10037}, 8)
      e:SET_INT({w = 10038}, 13)
      e:SUB_CALL(53)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(160)
      e:SET_INT({w = 10037}, 2)
      e:SET_INT({w = 10038}, 6)
      e:SUB_CALL(53)
      e:SUB_CALL(54)
      e:SET_INT({w = 10037}, 2)
      e:SET_INT({w = 10038}, 6)
      e:SUB_CALL(53)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:INC({w = 10015})
      e:at(280)
      e:JUMP(100, -304)
      e:setClock(100)
      goto J544
      e:END()
  end,

  [53] = function(e)
      e:at(0)
      e:SET_ANM(135)
      e:SET_FLOAT({w = 1176260608}, {r = 1176281088})
      e:op(0x03, 'ADD_FLOAT', {w = 1176261632}, {r = 1176260608}, 0.4487989544868469)
      e:op(0x0c, 'ADD_FLOAT', {w = 1176261632}, {r = 1176260608}, 0.4487989544868469)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176260608}, 0.4487989544868469)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176260608}, 3.1415927410125732)
      e:SET_INT({w = 10000}, 1)
      e:SET_INT({w = 10012}, 8)
      ::J172::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(657260547, {r = 10000}, {r = 1}, 1073741824, 1065353216, 1176261632, {r = 1048971922}, 516)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(657326083, {r = 10000}, {r = 1}, 1073741824, 1065353216, 1176262656, {r = 1048971922}, 4)
      e:at(4)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 1}, 1075838976, 1065353216, 1176261632, {r = 1036586971}, 516)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 1}, 1075838976, 1065353216, 1176262656, {r = 1036586971}, 4)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 2}, 1080033280, 1065353216, 1176261632, {r = 1036586971}, 516)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 2}, 1080033280, 1065353216, 1176262656, {r = 1036586971}, 4)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 3}, 1082549862, 1065353216, 1176261632, {r = 1036586971}, 516)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 3}, 1082549862, 1065353216, 1176262656, {r = 1036586971}, 4)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326083, {r = 10000}, {r = 4}, 1084856730, 1065353216, 1176261632, {r = 1036586971}, 516)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657260547, {r = 10000}, {r = 4}, 1084856730, 1065353216, 1176262656, {r = 1036586971}, 4)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(657260547, {r = 16}, 1, 1082130432, 1065353216, 1176263680, {r = 1044975579}, 516)
      e:INC({w = 10000})
      e:at(8)
      e:DEC_JUMP(0, -500, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J172
      end
      e:SUB_RET()
      e:END()
  end,

  [54] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 32)
      e:SUB_CALL(2)
      e:at(10)
      e:SET_ANM(142)
      e:PLAY_SOUND(15)
      e:SET_INT({w = 10012}, 8)
      e:SET_FLOAT({w = 1176261632}, 1.2000000476837158)
      e:SET_SHOOT_OFFSET(-1040187392, 0, 0)
      ::J152::
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(196617, 1, 1, 10005.0, {r = 1065353216}, 0.0, 0.2617993950843811, 516)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, 0.25)
      e:at(11)
      e:DEC_JUMP(10, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(10)
        goto J152
      end
      e:PLAY_SOUND(15)
      e:SET_INT({w = 10012}, 8)
      e:SET_FLOAT({w = 1176261632}, 1.2000000476837158)
      e:SET_SHOOT_OFFSET(1107296256, 0, 0)
      ::J324::
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(65545, 1, 1, 10005.0, {r = 1065353216}, 0.0, 0.2617993950843811, 516)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, 0.25)
      e:at(13)
      e:DEC_JUMP(11, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(11)
        goto J324
      end
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SUB_RET()
      e:END()
  end,

  [55] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:RUN_EX_INS(11, 0)
      e:SET_EX_INS(-1, 0)
      e:END_SPELLCARD()
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SPAWN_ITEMS(7)
      e:SPAWN_POINT_ITEMS(7)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_NUM_BOSS_LIFE_MARKERS(0)
      e:SET_LIFE(4400)
      e:SET_LIFE_CALLBACK(0, 2000, 75)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16744576)
      e:SET_BOSS_HEALTH(1, {r = 10066}, 4400, 16752800)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(70)
      e:SET_DEATH_TYPE(3)
      e:SET_DEATH_CALLBACK_SUB(56)
      e:at(180)
      e:SUB_CALL(70)
      e:END()
  end,

  [56] = function(e)
      e:at(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_MOVE_SPEED(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_CAN_BE_DAMAGED(0)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1086918619, -1068953637)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 0.15000000596046448)
      e:SET_TIMER_CALLBACK_THRESHOLD(-1)
      e:SET_LIFE_CALLBACK_THRESHOLD(-1)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10012}, 6)
      e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1.0, 1.0, 1.0)
      ::J212::
      e:at(1)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -1, {r = 1176260608}, 0, 0)
      e:at(2)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -1, {r = 1176260608}, 0, 0)
      e:at(3)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(4)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(6)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(7)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(8)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(9)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -128, {r = 1176260608}, 0, 0)
      e:at(10)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(22, 1, -128, {r = 1176260608}, 0, 0)
      e:PLAY_SOUND(7)
      e:DEC_JUMP(0, -776, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J212
      end
      e:PLAY_SOUND(18)
      e:SPAWN_MOVING_PARTICLES(22, 64, -8355585, -998653952, 0, 0)
      e:END_SPELLCARD()
      e:SET_BOSS(-1)
      e:SET_LIFE(0)
      e:RUN_EX_INS(11, 0)
      e:at(3010)
      e:UNIMP()
      e:END()
  end,

  [57] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 64.0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J404
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3300)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4718592, -283100121, -550813914, -113288391, -786040771, 1075996200, -2020939973, -740701201, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1368
      ::J404::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J732
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3300)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4784128, -283100121, -550813914, -113288391, -786040771, 1075996200, -601102533, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1368
      ::J732::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1060
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3300)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4849664, 539180071, -550813914, 1027566625, -819730629, -601105094, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1368
      ::J1060::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1368
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3300)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4915200, -180732889, -550813914, 1027566625, -415500998, -601109724, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1368::
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_ANM(128)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:op(0x01, 'SET_PERIODIC_CALLBACK', 9, 58)
      e:op(0x02, 'SET_PERIODIC_CALLBACK', 7, 58)
      e:op(0x04, 'SET_PERIODIC_CALLBACK', 6, 58)
      e:op(0x08, 'SET_PERIODIC_CALLBACK', 6, 58)
      e:MOVE_POS_TIME(60, 4, 1111490560, 1128267776, 0)
      e:at(570)
      e:OP0()
      ::J1596::
      e:SET_FLOAT({w = 1176298496}, 320.0)
      e:SET_FLOAT({w = 1176299520}, {r = 1176275968})
      e:SUB_CALL(59)
      e:at(660)
      e:SET_FLOAT({w = 1176298496}, 64.0)
      e:SET_FLOAT({w = 1176299520}, {r = 1176275968})
      e:SUB_CALL(60)
      e:at(750)
      e:JUMP(570, -112)
      e:setClock(570)
      goto J1596
      e:END()
  end,

  [58] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SUB_FLOAT({w = 1176262656}, 192.0, {r = 1176274944})
      e:SUB_FLOAT({w = 1176263680}, 32.0, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176262656}, {r = 1176263680}, 0)
      e:MOD({w = 10000}, {r = 10000}, 64)
      e:op(0x07, 'SUB_FLOAT', {w = 1176261632}, 2.5, {r = 1176261632})
      e:op(0x08, 'SUB_FLOAT', {w = 1176261632}, 3.5999999046325684, {r = 1176261632})
      e:JUMP_IF_GEQ({r = 10000}, 32, 0, 116)
      if e:took_jump() then
        e:setClock(0)
        goto J296
      end
      e:SPAWN_BULLET_PATTERN_RING_ABS(65546, 1, 1, 1176261632, {r = 1065353216}, 1176260608, {r = 1053364187}, 514)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.10431069135665894)
      e:JUMP(0, 88)
      e:setClock(0)
      goto J364
      ::J296::
      e:SPAWN_BULLET_PATTERN_RING_ABS(65546, 1, 1, 1176261632, {r = 1065353216}, 1176260608, {r = 1053364187}, 514)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.10431069135665894)
      ::J364::
      e:INC({w = 10000})
      e:SUB_RET()
      e:END()
  end,

  [59] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 4)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_ANM(137)
      e:at(20)
      e:SET_ANM(133)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(134)
      e:RUN_EX_INS(11, 0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, 7.0)
      e:SPAWN_ENEMY_ABS(61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x04, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 57.0)
      e:op(0x04, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x04, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -71.0)
      e:op(0x04, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 49.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -63.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 105.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -119.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:at(110)
      e:RUN_EX_INS(12, 0)
      e:op(0x0c, 'RUN_EX_INS', 21, 0)
      e:PLAY_SOUND(35)
      e:SUB_RET()
      e:END()
  end,

  [60] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 4)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_ANM(139)
      e:at(20)
      e:SET_ANM(135)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(136)
      e:RUN_EX_INS(11, 0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, 7.0)
      e:SPAWN_ENEMY_ABS(61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x04, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 57.0)
      e:op(0x04, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x04, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -71.0)
      e:op(0x04, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 49.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -63.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, 105.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:op(0x08, 'ADD_FLOAT', {w = 1176260608}, {r = 1176275968}, -119.0)
      e:op(0x08, 'SPAWN_ENEMY_ABS', 61, 1128267776, {r = 1176260608}, 0, 1, -2, 10)
      e:at(110)
      e:RUN_EX_INS(12, 1)
      e:op(0x0c, 'RUN_EX_INS', 21, 1)
      e:PLAY_SOUND(35)
      e:SUB_RET()
      e:END()
  end,

  [61] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(384.0, 32.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(143)
      e:SET_IS_HITTABLE(0)
      e:at(56)
      e:UNIMP()
      e:END()
  end,

  [62] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 64.0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:JUMP_IF_NEQ({r = 10016}, 2, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J404
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5111808, 792586533, -550813914, 138023206, 488924476, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(240, 328)
      e:setClock(240)
      goto J712
      ::J404::
      e:JUMP_IF_NEQ({r = 10016}, 3, 240, 308)
      if e:took_jump() then
        e:setClock(240)
        goto J712
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5177344, 792586533, -550813914, 138023206, 488924476, -538540150, -1008809020, -601126967, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J712::
      e:SET_INVINCIBILITY_TIMER(360)
      e:SET_ANM(128)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:at(330)
      e:OP0()
      e:SPAWN_ENEMY_ABS(63, 0, 0, 0, 1, -2, 10)
      e:at(390)
      e:OP0()
      e:at(450)
      e:OP0()
      ::J892::
      e:SUB_CALL(64)
      e:MOVE_POS_TIME(60, 4, {r = 1176278016}, {r = 1176275968}, 0)
      e:at(510)
      e:JUMP(450, -48)
      e:setClock(450)
      goto J892
      e:END()
  end,

  [63] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_HAS_NO_COLLISION(1)
      ::J104::
      e:RAND_FLOAT({w = 1176260608}, 1138753536)
      e:SET_SHOOT_OFFSET(-1065353216, {r = 1176260608}, 0)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176262656}, 1056964608, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176262656}, 1063675494, 1056964608)
      e:SPAWN_BULLET_PATTERN_RING_ABS(393217, 1, 1, 1176262656, {r = 1065353216}, 0, 1053364187, 514)
      e:op(0x04, 'SET_WAIT_TIMER', 1)
      e:RAND_FLOAT({w = 1176260608}, 1138753536)
      e:SET_SHOOT_OFFSET(1136787456, {r = 1176260608}, 0)
      e:at(2)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176262656}, 1056964608, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176262656}, 1063675494, 1056964608)
      e:SPAWN_BULLET_PATTERN_RING_ABS(131073, 1, 1, 1176262656, {r = 1065353216}, 1078530011, 1053364187, 514)
      e:at(4)
      e:JUMP(0, -288)
      e:setClock(0)
      goto J104
      e:END()
  end,

  [64] = function(e)
      e:at(0)
      e:SET_ANM(137)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 8)
      e:SUB_CALL(2)
      e:SET_ANM(141)
      e:SPAWN_ENEMY_ABS(65, {r = 1176274944}, 1131937792, 0, 1, -2, 10)
      e:PLAY_SOUND(35)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_EX_INS(13, 1)
      e:SET_INT({w = 10012}, 11)
      ::J204::
      e:at(10)
      e:PLAY_SOUND(35)
      e:DEC_JUMP(0, -16, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J204
      end
      e:RUN_EX_INS(10, 2)
      e:SET_INT({w = 10012}, 5)
      ::J284::
      e:at(20)
      e:PLAY_SOUND(35)
      e:DEC_JUMP(10, -16, {r = 10012})
      if e:took_jump() then
        e:setClock(10)
        goto J284
      end
      e:RUN_EX_INS(11, 0)
      e:RUN_EX_INS(14, 1)
      e:SET_EX_INS(-1, 1)
      e:PLAY_SOUND(15)
      e:at(80)
      e:SUB_RET()
      e:END()
  end,

  [65] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(144)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_IS_HITTABLE(0)
      e:at(180)
      e:UNIMP()
      e:END()
  end,

  [66] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 320.0)
      e:SET_FLOAT({w = 1176291328}, 224.0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J416
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(4980736, 1160040760, -550813914, 2099386684, 1579620668, 289170984, -2020992194, -740701201, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(240, 328)
      e:setClock(240)
      goto J724
      ::J416::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 308)
      if e:took_jump() then
        e:setClock(240)
        goto J724
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5046272, 1160040760, -550813914, 2099386684, 1579620668, 289170984, -601154754, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J724::
      e:SET_INVINCIBILITY_TIMER(360)
      e:SET_ANM(128)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:at(260)
      e:OP0()
      ::J828::
      e:SET_FLOAT({w = 1176298496}, 64.0)
      e:SET_FLOAT({w = 1176299520}, 224.0)
      e:SUB_CALL(69)
      e:SET_FLOAT({w = 1176298496}, 320.0)
      e:SET_FLOAT({w = 1176299520}, 224.0)
      e:SUB_CALL(69)
      e:JUMP(260, -112)
      e:setClock(260)
      goto J828
      e:END()
  end,

  [67] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(146)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_IS_HITTABLE(0)
      e:at(120)
      e:SET_INT({w = 10012}, 5)
      e:SET_FLOAT({w = 1176260608}, -160.0)
      e:RAND_FLOAT_ADD({w = 1176261632}, -1106900334, 1057360530)
      ::J168::
      e:SET_SHOOT_OFFSET(0, {r = 1176260608}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393218, 2, 2, 1077516698, 1065353216, 1070141403, 1176261632, {r = 514})
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 393218, 4, 2, 1077516698, 1065353216, 1070141403, 1176261632, {r = 514})
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 32.0)
      e:at(132)
      e:DEC_JUMP(120, -136, {r = 10012})
      if e:took_jump() then
        e:setClock(120)
        goto J168
      end
      e:UNIMP()
      e:END()
  end,

  [68] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(147)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_IS_HITTABLE(0)
      e:at(120)
      e:SET_INT({w = 10012}, 5)
      e:SET_FLOAT({w = 1176260608}, 160.0)
      ::J144::
      e:SET_SHOOT_OFFSET(0, {r = 1176260608}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655362, 2, 2, 1072064102, 1065353216, -1077342245, 1057360530, 514)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655362, 4, 2, 1075419546, 1065353216, -1077342245, 1057360530, 514)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 32.0)
      e:at(132)
      e:DEC_JUMP(120, -136, {r = 10012})
      if e:took_jump() then
        e:setClock(120)
        goto J144
      end
      e:UNIMP()
      e:END()
  end,

  [69] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 4)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_FLOAT({w = 1176260608}, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, {r = 1176290304}, {r = 1176274944})
      e:SET_ANM(139)
      e:at(20)
      e:SET_ANM(135)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:JUMP_IF_GEQ_FLOAT({r = 1176290304}, 192.0, 50, 64)
      if e:took_jump() then
        e:setClock(50)
        goto J292
      end
      e:SET_ANM(136)
      e:JUMP(50, 36)
      e:setClock(50)
      goto J308
      ::J292::
      e:SET_ANM(134)
      ::J308::
      e:RUN_EX_INS(11, 0)
      e:SET_INT({w = 10012}, 5)
      e:MUL({w = 10013}, {r = 10012}, 2)
      e:SUB({w = 10013}, {r = 10013}, 2)
      e:DIV_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176269824})
      ::J420::
      e:SPAWN_ENEMY_ABS(67, {r = 1176260608}, 1130364928, 0, 1, -2, 10)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:at(56)
      e:SPAWN_ENEMY_ABS(68, {r = 1176260608}, 1130364928, 0, 1, -2, 10)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:at(62)
      e:DEC_JUMP(50, -128, {r = 10012})
      if e:took_jump() then
        e:setClock(50)
        goto J420
      end
      e:at(122)
      e:PLAY_SOUND(35)
      e:SUB_RET()
      e:END()
  end,

  [70] = function(e)
      e:at(0)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:SET_FLOAT({w = 1176290304}, 352.0)
      e:SET_FLOAT({w = 1176291328}, 416.0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J432
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5242880, -283064774, -550813914, 1446596390, -801432538, -873494646, 730321881, -1431655716, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1396
      ::J432::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J760
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5308416, -283064774, -550813914, 1446596390, -801432538, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1396
      ::J760::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1088
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5373952, 138069562, -550813914, 1327910715, -350217690, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1396
      ::J1088::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1396
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5439488, -180697542, -550813914, 1345849147, -265992411, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1396::
      e:SET_TIMER_CALLBACK_SUB(75)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:SET_INVINCIBILITY_TIMER(600)
      e:SET_ANM(128)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:at(540)
      e:SET_FLOAT({w = 1176298496}, 32.0)
      e:SET_FLOAT({w = 1176299520}, {r = 1176275968})
      e:SUB_CALL(71)
      e:MOVE_POS_TIME(120, 4, 1111490560, 1119879168, 0)
      e:SPAWN_ENEMY_ABS(72, 0, 0, 0, 1, -2, 10)
      e:at(660)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1121976320)
      ::J1676::
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(720)
      e:SUB_CALL(73)
      e:at(730)
      e:JUMP(660, -68)
      e:setClock(660)
      goto J1676
      e:END()
  end,

  [71] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 20)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 2)
      e:PLAY_SOUND(35)
      e:SET_ANM(139)
      e:at(20)
      e:SET_ANM(135)
      e:at(50)
      e:SET_POS({w = 1176290304}, {r = 1176291328}, 0)
      e:PLAY_SOUND(15)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(136)
      e:RUN_EX_INS(11, 0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176275968}, 16.0)
      e:SPAWN_ENEMY_ABS(74, 1128267776, {r = 1176260608}, 0, 30000, -2, 10)
      e:at(110)
      e:RUN_EX_INS(12, 0)
      e:PLAY_SOUND(35)
      e:SUB_RET()
      e:END()
  end,

  [72] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_INT({w = 10015}, 0)
      e:SET_INT({w = 10000}, 4)
      e:op(0x01, 'SET_FLOAT', {w = 1176263680}, 0.4000000059604645)
      e:op(0x02, 'SET_FLOAT', {w = 1176263680}, 0.5)
      e:op(0x04, 'SET_FLOAT', {w = 1176263680}, 0.6000000238418579)
      e:op(0x08, 'SET_FLOAT', {w = 1176263680}, 0.800000011920929)
      ::J224::
      e:RAND_FLOAT({w = 1176260608}, 1138753536)
      e:SET_SHOOT_OFFSET(-1065353216, {r = 1176260608}, 0)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1056964608, 1056964608)
      e:RAND_FLOAT({w = 1176260608}, 1136656384)
      e:RAND_FLOAT_ADD({w = 1176261632}, 1107296256, 1137836032)
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:RAND_FLOAT_ADD({w = 1176262656}, {r = 1176263680}, 1050253722)
      e:SPAWN_BULLET_PATTERN_RING_ABS(393218, 1, 1, 1176262656, {r = 1065353216}, -1077342245, 1053364187, 514)
      e:INC({w = 10015})
      e:ADD_FLOAT({w = 1176263680}, {r = 1176263680}, 0.0010000000474974513)
      e:MOD({w = 10001}, {r = 10015}, 60)
      e:JUMP_IF_NEQ({r = 10001}, 0, 0, 72)
      if e:took_jump() then
        e:setClock(0)
        goto J564
      end
      e:JUMP_IF_LEQ({r = 10000}, 0, 0, 44)
      if e:took_jump() then
        e:setClock(0)
        goto J564
      end
      e:DEC({w = 10000})
      ::J564::
      e:SET_WAIT_TIMER({w = 10000})
      e:op(0x01, 'SET_WAIT_TIMER', 8)
      e:op(0x02, 'SET_WAIT_TIMER', 6)
      e:op(0x04, 'SET_WAIT_TIMER', 4)
      e:op(0x08, 'SET_WAIT_TIMER', 3)
      e:JUMP(0, -420)
      e:setClock(0)
      goto J224
      e:END()
  end,

  [73] = function(e)
      e:at(0)
      e:SET_ANM(137)
      e:at(30)
      e:SET_ANM(141)
      e:PLAY_SOUND(15)
      e:SET_FLOAT({w = 1176260608}, {r = 1176281088})
      e:op(0x01, 'SET_INT', {w = 10012}, 7)
      e:op(0x02, 'SET_INT', {w = 10012}, 12)
      e:op(0x04, 'SET_INT', {w = 10012}, 12)
      e:op(0x08, 'SET_INT', {w = 10012}, 16)
      e:SET_FLOAT({w = 1176261632}, 0.5)
      e:SET_FLOAT({w = 1176262656}, 0.7853981852531433)
      ::J188::
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(65543, 3, 1, 1176261632, {r = 1065353216}, 1176260608, {r = 1176262656}, {r = 514})
      e:ADD_FLOAT({w = 1176263680}, {r = 1176260608}, 3.1415927410125732)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(65543, 6, 1, 1176261632, {r = 1065353216}, 1176263680, {r = 1057360530}, 512)
      e:op(0x01, 'ADD_FLOAT', {w = 1176261632}, {r = 1176261632}, 0.18000000715255737)
      e:op(0x02, 'ADD_FLOAT', {w = 1176261632}, {r = 1176261632}, 0.20000000298023224)
      e:op(0x04, 'ADD_FLOAT', {w = 1176261632}, {r = 1176261632}, 0.2199999988079071)
      e:op(0x08, 'ADD_FLOAT', {w = 1176261632}, {r = 1176261632}, 0.30000001192092896)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, 0.027270769700407982)
      e:at(32)
      e:DEC_JUMP(30, -232, {r = 10012})
      if e:took_jump() then
        e:setClock(30)
        goto J188
      end
      e:SUB_RET()
      e:END()
  end,

  [74] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(4412.0, 32.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(145)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:SET_CAN_BE_DAMAGED(0)
      e:at(30000)
      e:UNIMP()
      e:END()
  end,

  [75] = function(e)
      e:at(0)
      e:END_SPELLCARD()
      e:SPAWN_ITEMS(7)
      e:SPAWN_POINT_ITEMS(7)
      e:SET_INVINCIBILITY_TIMER(360)
      e:at(60)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 96.0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 180, 328)
      if e:took_jump() then
        e:setClock(180)
        goto J464
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5505024, 1227226169, -550813914, -969212871, 1982228008, -2020990918, -740701201, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(180)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(540, 984)
      e:setClock(540)
      goto J1428
      ::J464::
      e:JUMP_IF_NEQ({r = 10016}, 1, 300, 328)
      if e:took_jump() then
        e:setClock(300)
        goto J792
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5570560, 1227226169, -550813914, -969212871, 1982228008, -601153478, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(300)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(540, 656)
      e:setClock(540)
      goto J1428
      ::J792::
      e:JUMP_IF_NEQ({r = 10016}, 2, 420, 328)
      if e:took_jump() then
        e:setClock(420)
        goto J1120
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5636096, -283050951, -550813914, 71507748, 726425376, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(420)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(540, 328)
      e:setClock(540)
      goto J1428
      ::J1120::
      e:JUMP_IF_NEQ({r = 10016}, 3, 540, 308)
      if e:took_jump() then
        e:setClock(540)
        goto J1428
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3960)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5701632, -180683719, -550813914, 438822180, 71507748, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(540)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1428::
      e:SET_ANM(128)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1124073472)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      ::J1532::
      e:SUB_CALL(77)
      e:at(600)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(660)
      e:JUMP(540, -68)
      e:setClock(540)
      goto J1532
      e:END()
  end,

  [76] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(26)
      e:SET_HAS_NO_COLLISION(1)
      e:op(0x01, 'MOVE_DIR_TIME', 0, 0, {r = 1176260608}, 6.0)
      e:op(0x0e, 'MOVE_DIR_TIME', 0, 0, {r = 1176260608}, 4.199999809265137)
      e:op(0x01, 'SET_INT', {w = 10012}, 30)
      e:op(0x0e, 'SET_INT', {w = 10012}, 45)
      e:SET_FLOAT({w = 1176264704}, 60.0)
      e:SET_INT({w = 10002}, 1)
      ::J240::
      e:SET_INT({w = 10003}, {r = 10008})
      e:INIT_BULLET_CMD(0, 8192, 0, {r = 10003}, -1, -1082130432, -1082130432)
      e:RAND_SIGN_FLOAT({w = 1176265728}, 1020688208)
      e:INIT_BULLET_CMD(1, 32, 0, 60, -1, 1020054733, 0)
      e:SET_FLOAT({w = 1176261632}, {r = 1176317952})
      e:COS({w = 1176262656}, {r = 1176261632})
      e:SIN({w = 1176263680}, {r = 1176261632})
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176264704})
      e:MUL_FLOAT({w = 1176263680}, {r = 1176263680}, {r = 1176264704})
      e:SET_SHOOT_OFFSET({w = 1176262656}, {r = 1176263680}, 0)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, 3.1415927410125732)
      e:SUB_FLOAT({w = 1176264704}, {r = 1176264704}, 0.5)
      e:SUB({w = 10002}, 3, {r = 10002})
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(655360006, {r = 1}, 10002, {r = 1065353216}, 1053609165, 1176261632, {r = 0}, 8740)
      e:at(1)
      e:DEC_JUMP(0, -368, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J240
      end
      e:UNIMP()
      e:END()
  end,

  [77] = function(e)
      e:at(0)
      e:SET_ANM(137)
      e:at(12)
      e:RUN_EX_INS(10, 3)
      e:PLAY_SOUND(35)
      e:SET_INT({w = 10037}, 10)
      e:SET_INT({w = 10038}, 8)
      e:SUB_CALL(2)
      e:at(20)
      e:SET_ANM(141)
      e:PLAY_SOUND(15)
      e:RUN_EX_INS(11, 0)
      e:SET_FLOAT({w = 1176261632}, {r = 1176281088})
      e:SET_FLOAT({w = 1176260608}, {r = 1176261632})
      e:SET_INT({w = 10000}, 2)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10000}, 4)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176261632}, 0.6283185482025146)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10000}, 6)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176261632}, 1.2566370964050293)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10000}, 14)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176261632}, 0.6283185482025146)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10000}, 13)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176261632}, 1.2566370964050293)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:JUMP_IF_LT({r = 10016}, 2, 20, 268)
      if e:took_jump() then
        e:setClock(20)
        goto J904
      end
      e:SET_INT({w = 10000}, 8)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176261632}, 1.884955644607544)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10000}, 11)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176261632}, 1.884955644607544)
      e:SPAWN_ENEMY_REL(76, 0, 0, 0, 1, -2, 10)
      e:JUMP_IF_NEQ({r = 10016}, 3, 20, 72)
      if e:took_jump() then
        e:setClock(20)
        goto J904
      end
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(10, 3, 2, 3.5, 1.0, 0.0, 0.6283185482025146, 516)
      ::J904::
      e:SUB_RET()
      e:END()
  end,

}

return stage
