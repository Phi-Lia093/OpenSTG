-- Stage 6 enemy scripts and timeline, transcribed from ecldata6.ecl.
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
      { 720, 11, 0, 1134559232, 1121976320, 0, 80, 2, 1500 },
      { 730, 11, 0, 1134034944, 1119879168, 0, 80, 0, 1500 },
      { 740, 11, 0, 1133510656, 1117782016, 0, 80, 1, 1500 },
      { 750, 11, 0, 1132462080, 1115684864, 0, 80, 1, 1500 },
      { 950, 9, 0, 1115684864, 1121976320, 0, 80, 2, 1500 },
      { 960, 9, 0, 1117782016, 1119879168, 0, 80, 0, 1500 },
      { 970, 9, 0, 1119879168, 1117782016, 0, 80, 1, 1500 },
      { 980, 9, 0, 1124073472, 1115684864, 0, 80, 1, 1500 },
      { 1180, 11, 0, 1130364928, 1121976320, 0, 80, 2, 1500 },
      { 1190, 9, 0, 1115684864, 1121976320, 0, 80, 2, 1500 },
      { 1200, 11, 0, 1133510656, 1119879168, 0, 80, 0, 1500 },
      { 1210, 9, 0, 1124073472, 1119879168, 0, 80, 0, 1500 },
      { 1220, 11, 0, 1134559232, 1117782016, 0, 80, 1, 1500 },
      { 1230, 9, 0, 1119879168, 1117782016, 0, 80, 1, 1500 },
      { 1240, 11, 0, 1132462080, 1115684864, 0, 80, 1, 1500 },
      { 1250, 9, 0, 1126170624, 1115684864, 0, 80, 1, 1500 },
      { 1310, 11, 0, 1130364928, 1121976320, 0, 80, 1, 1500 },
      { 1320, 9, 0, 1115684864, 1121976320, 0, 80, 1, 1500 },
      { 1330, 11, 0, 1133510656, 1119879168, 0, 80, 1, 1500 },
      { 1340, 9, 0, 1124073472, 1119879168, 0, 80, 1, 1500 },
      { 1350, 11, 0, 1134559232, 1117782016, 0, 80, 1, 1500 },
      { 1360, 9, 0, 1119879168, 1117782016, 0, 80, 1, 1500 },
      { 1370, 11, 0, 1132462080, 1115684864, 0, 80, 2, 1500 },
      { 1380, 9, 0, 1126170624, 1115684864, 0, 80, 2, 1500 },
      { 1440, 11, 0, 1130364928, 1121976320, 0, 80, 1, 1500 },
      { 1450, 9, 0, 1107296256, 1121976320, 0, 80, 1, 1500 },
      { 1460, 11, 0, 1133510656, 1119879168, 0, 80, 1, 1500 },
      { 1470, 9, 0, 1124073472, 1115684864, 0, 80, 1, 1500 },
      { 1480, 11, 0, 1135607808, 1117782016, 0, 80, 1, 1500 },
      { 1490, 9, 0, 1115684864, 1117782016, 0, 80, 1, 1500 },
      { 1500, 11, 0, 1132462080, 1115684864, 0, 80, 2, 1500 },
      { 1510, 9, 0, 1126170624, 1115684864, 0, 80, 2, 1500 },
      { 1530, 15, 0, 1130364928, 1121976320, 0, 80, 1, 1500 },
      { 1536, 13, 0, 1115684864, 1121976320, 0, 80, 1, 1500 },
      { 1542, 15, 0, 1133510656, 1119879168, 0, 80, 1, 1500 },
      { 1548, 13, 0, 1124073472, 1119879168, 0, 80, 1, 1500 },
      { 1554, 15, 0, 1134559232, 1117782016, 0, 80, 1, 1500 },
      { 1560, 13, 0, 1119879168, 1117782016, 0, 80, 1, 1500 },
      { 1566, 15, 0, 1132462080, 1115684864, 0, 80, 2, 1500 },
      { 1572, 13, 0, 1126170624, 1115684864, 0, 80, 2, 1500 },
      { 1578, 13, 0, 1115684864, 1121976320, 0, 80, 1, 1500 },
      { 1584, 15, 0, 1133510656, 1119879168, 0, 80, 1, 1500 },
      { 1590, 13, 0, 1124073472, 1119879168, 0, 80, 1, 1500 },
      { 1596, 15, 0, 1134559232, 1117782016, 0, 80, 1, 1500 },
      { 1602, 13, 0, 1119879168, 1117782016, 0, 80, 1, 1500 },
      { 1608, 15, 0, 1132462080, 1115684864, 0, 80, 2, 1500 },
      { 1614, 13, 0, 1126170624, 1115684864, 0, 80, 2, 1500 },
      { 1914, 2, 8 },
      { 1914, 18, 0, 0, 0, 0, 1, -2, 200000 },
      { 1915, 0, 9 },
      { 1916, 0, 10, 0, 0 },
      { 1917, 0, 12 },
      { 1918, 17, 0, 0, 0, 0, 80, -2, 1500 },
      { 2518, 0, 8 },
      { 2519, 0, 9 },
      { 2519, 28, 0, 0, 0, 0, 1, -2, 200000 },
      { 2520, 0, 9 },
      { 2521, 0, 10, 0, 0 },
      { 2522, 0, 12 },
      { 2642, 1, 8 },
      { 2643, 0, 9 },
    },
    {
      { 1, 1, 0, 1117782016, -1040187392, 0, 80, -1, 600 },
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
      e:SPAWN_MOVING_PARTICLES(31, 64, -1, 0, 0, 0)
      e:SET_INT({w = 10012}, 100)
      ::J188::
      e:SPAWN_MOVING_PARTICLES(31, 2, -1, 0, 0, 0)
      e:at(4)
      e:DEC_JUMP(0, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J188
      end
      e:SET_INT({w = 10012}, 1170)
      ::J268::
      e:SPAWN_MOVING_PARTICLES(31, 2, -1, 0, 0, 0)
      e:at(8)
      e:DEC_JUMP(4, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(4)
        goto J268
      end
      ::J328::
      e:SPAWN_MOVING_PARTICLES(31, 4, -1, 0, 0, 0)
      e:at(12)
      e:JUMP(8, -36)
      e:setClock(8)
      goto J328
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
      e:SET_FLOAT({w = 1176260608}, -8.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176274944})
      e:RAND_SIGN_FLOAT({w = 1176262656}, 1125122048)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1125122048)
      e:INIT_INTERP({w = 1176274944}, 120, 7, 0, {r = 1176274944}, {r = 1176260608}, {r = 1176262656}, {r = 1176263680})
      e:SET_FLOAT({w = 1176260608}, 150.0)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176275968}, {r = 1176260608})
      e:SET_FLOAT({w = 1176262656}, 36.0)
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
      e:SET_ANM(30)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_VM_AUTO_ROTATE(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_TRAIL(25, 48, 16, 1)
      e:SET_FLOAT({w = 1176260608}, 14.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176274944})
      e:RAND_SIGN_FLOAT({w = 1176262656}, 1125122048)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1125122048)
      e:INIT_INTERP({w = 1176274944}, 80, 7, 0, {r = 1176260608}, {r = 1176274944}, {r = 1176262656}, {r = 1176263680})
      e:SET_FLOAT({w = 1176260608}, 161.0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176275968})
      e:SET_FLOAT({w = 1176262656}, 17.0)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, -1.0)
      e:RAND_SIGN_FLOAT({w = 1176263680}, 1107296256)
      e:INIT_INTERP({w = 1176275968}, 80, 7, 0, {r = 1176260608}, {r = 1176275968}, {r = 1176262656}, {r = 1176263680})
      e:at(80)
      e:SUB_RET()
      e:END()
  end,

  [9] = function(e)
      e:at(0)
      e:SUB_CALL(8)
      e:SPAWN_ENEMY_REL(10, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [10] = function(e)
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
      e:SET_INT({w = 10012}, 28)
      ::J260::
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176260608}, 1065353216, 1056964608)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176260608}, 1073741824, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176260608}, 1077936128, 1056964608)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 1, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 3, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 5, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 5, 2, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:at(5)
      e:DEC_JUMP(0, -248, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [11] = function(e)
      e:at(0)
      e:SUB_CALL(8)
      e:SPAWN_ENEMY_REL(12, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [12] = function(e)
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
      e:SET_INT({w = 10012}, 28)
      ::J260::
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176260608}, 1065353216, 1056964608)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176260608}, 1073741824, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176260608}, 1077936128, 1056964608)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 1, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 3, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 2, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:at(5)
      e:DEC_JUMP(0, -248, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [13] = function(e)
      e:at(0)
      e:SUB_CALL(8)
      e:SPAWN_ENEMY_REL(14, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [14] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(7)
      e:MOVE_DIR_TIME(0, 0, 0.0, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:SET_FLOAT({w = 1176260608}, 3.1415927410125732)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 28)
      ::J260::
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176260608}, 1065353216, 1056964608)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176260608}, 1073741824, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176260608}, 1077936128, 1056964608)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 1, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 3, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 5, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 393222, 5, 2, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:at(5)
      e:DEC_JUMP(0, -248, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [15] = function(e)
      e:at(0)
      e:SUB_CALL(8)
      e:SPAWN_ENEMY_REL(16, 0, 0, 0, {r = 10027}, {r = 10070}, {r = 10071})
      e:SET_INT({w = 10070}, -2)
      e:SET_INT({w = 10071}, 0)
      e:SET_INT({w = 10027}, 0)
      e:END()
  end,

  [16] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_ANM(27)
      e:SET_INVINCIBILITY_TIMER(10)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(7)
      e:MOVE_DIR_TIME(0, 0, 3.1415927410125732, 0.0)
      e:SET_MOVE_ACCEL(1017370378)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:INIT_BULLET_CMD(0, 1, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 28)
      ::J260::
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176260608}, 1065353216, 1056964608)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176260608}, 1073741824, 1056964608)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176260608}, 1077936128, 1056964608)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 1, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 3, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 1, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 131078, 5, 2, 1176260608, {r = 1056964608}, 1176317952, {r = 1070141403}, 515)
      e:at(5)
      e:DEC_JUMP(0, -248, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J260
      end
      e:END()
  end,

  [17] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_SCRIPT_WAIT_TIME(1)
      e:UNIMP()
      e:END()
  end,

  [18] = function(e)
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
      e:SET_DEATH_CALLBACK_SUB(26)
      e:SET_TIMER_CALLBACK_THRESHOLD(18000)
      e:SET_TIMER_CALLBACK_SUB(27)
      e:SET_POS(-1040187392, 1107296256, 0)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1124073472, 0)
      e:SET_INTERRUPT(19, 0)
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

  [19] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:SET_INVINCIBILITY_TIMER(60)
      e:SET_LIFE(15000)
      e:SET_BOSS_HEALTH(0, 0, 1500, 16752800)
      e:SET_LIFE_CALLBACK(0, 1500, 23)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(26)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(27)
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
      e:SET_FLOAT({w = 1176298496}, 112.0)
      e:SET_INT({w = 10037}, 8)
      e:SET_INT({w = 10038}, 13)
      e:SUB_CALL(20)
      e:at(160)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(220)
      e:SET_FLOAT({w = 1176298496}, 96.0)
      e:SET_INT({w = 10037}, 11)
      e:SET_INT({w = 10038}, 14)
      e:SUB_CALL(20)
      e:at(310)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(370)
      e:SUB_CALL(21)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(50, 4, {r = 1176260608}, 2.5)
      e:at(420)
      e:SUB_CALL(22)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(30, 4, {r = 1176260608}, 2.5)
      e:at(450)
      e:SUB_CALL(21)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(10, 4, {r = 1176260608}, 2.5)
      e:at(460)
      e:SUB_CALL(22)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:INC({w = 10015})
      e:at(560)
      e:JUMP(60, -544)
      e:setClock(60)
      goto J420
      e:END()
  end,

  [20] = function(e)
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
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 657260547, {r = 10000}, {r = 1}, 1065353216, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 657260547, {r = 10000}, {r = 1}, 1069547520, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 657260547, {r = 10000}, {r = 1}, 1071225242, 1065353216, 1176260608, {r = 1049770515}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 657260547, {r = 10000}, {r = 1}, 1073741824, 1065353216, 1176260608, {r = 1048971922}, 8706)
      e:at(5)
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
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326083, {r = 10000}, {r = 1}, 1065353216, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326083, {r = 10000}, {r = 1}, 1069547520, 1065353216, 1176260608, {r = 1050728828}, 8706)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326083, {r = 10000}, {r = 1}, 1071225242, 1065353216, 1176260608, {r = 1049770515}, 8706)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326083, {r = 10000}, {r = 1}, 1073741824, 1065353216, 1176260608, {r = 1048971922}, 8706)
      e:JUMP_IF_GEQ({r = 10000}, 24, 5, 76)
      if e:took_jump() then
        e:setClock(5)
        goto J1256
      end
      e:op(0x01, 'ADD', {w = 10000}, {r = 10000}, 3)
      e:op(0x0e, 'ADD', {w = 10000}, {r = 10000}, 5)
      ::J1256::
      e:at(10)
      e:DEC_JUMP(0, -972, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J284
      end
      e:SET_ANM(128)
      e:SUB_RET()
      e:END()
  end,

  [21] = function(e)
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

  [22] = function(e)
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

  [23] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 180.0)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1132462080)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J396
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(2400)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5767168, 322564146, -550813914, -448905182, 1614616892, -2020987097, -740701201, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 956)
      e:setClock(480)
      goto J1332
      ::J396::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J724
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(2400)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5832704, 322564146, -550813914, -448905182, 1614616892, -601149657, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 628)
      e:setClock(480)
      goto J1332
      ::J724::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1052
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(2400)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5898240, 322564146, -550813914, -448905182, 1614616892, -2020987097, -824652830, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 300)
      e:setClock(480)
      goto J1332
      ::J1052::
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(2400)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(5963776, 322564146, -550813914, -448905182, 1614616892, -2020987097, -876290074, -2016820258, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1332::
      e:SET_TIMER_CALLBACK_SUB(27)
      e:SET_ANM(128)
      ::J1364::
      e:SET_FLOAT({w = 1176298496}, 0.7853981852531433)
      e:SET_INT({w = 10037}, 8)
      e:SUB_CALL(24)
      e:SET_FLOAT({w = 1176298496}, -0.7853981852531433)
      e:SET_INT({w = 10037}, 8)
      e:SUB_CALL(24)
      e:SET_FLOAT({w = 1176298496}, 0.942477822303772)
      e:SET_INT({w = 10037}, 12)
      e:SUB_CALL(24)
      e:SET_FLOAT({w = 1176298496}, -1.346396803855896)
      e:SET_INT({w = 10037}, 16)
      e:SUB_CALL(24)
      e:JUMP(480, -224)
      e:setClock(480)
      goto J1364
      e:END()
  end,

  [24] = function(e)
      e:at(0)
      e:SET_INT({w = 10037}, 4)
      e:SET_INT({w = 10038}, 12)
      e:SUB_CALL(2)
      e:RUN_EX_INS(10, 1)
      e:PLAY_SOUND(35)
      e:SET_ANM(137)
      e:at(50)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_ANM(141)
      e:RUN_EX_INS(11, 0)
      e:SET_FLOAT({w = 1176265728}, 0.0)
      e:SET_FLOAT({w = 1176264704}, 1.5707963705062866)
      e:SET_INT({w = 10012}, {r = 10029})
      ::J224::
      e:COS({w = 1176260608}, {r = 1176265728})
      e:SIN({w = 1176261632}, {r = 1176265728})
      e:MUL_FLOAT({w = 1176260608}, {r = 1176260608}, 1121976320)
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1121976320)
      e:SPAWN_ENEMY_REL(25, {r = 1176260608}, {r = 1176261632}, 0, 1, -2, 10)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, {r = 1176290304})
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, {r = 1176290304})
      e:NORMALIZE_ANGLE({w = 1176265728})
      e:NORMALIZE_ANGLE({w = 1176264704})
      e:at(53)
      e:DEC_JUMP(50, -208, {r = 10012})
      if e:took_jump() then
        e:setClock(50)
        goto J224
      end
      e:at(155)
      e:SUB_RET()
      e:END()
  end,

  [25] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(384.0, 32.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(146)
      e:PLAY_SOUND(15)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_PRIMARY_VM_ROT_Z({w = 1176264704})
      e:at(60)
      e:SET_INT({w = 10012}, 14)
      e:op(0x01, 'SET_FLOAT', {w = 1176291328}, 1.0)
      e:op(0x02, 'SET_FLOAT', {w = 1176291328}, 1.2000000476837158)
      e:op(0x04, 'SET_FLOAT', {w = 1176291328}, 1.5)
      e:op(0x08, 'SET_FLOAT', {w = 1176291328}, 1.7999999523162842)
      e:COS({w = 1176260608}, {r = 1176264704})
      e:SIN({w = 1176261632}, {r = 1176264704})
      e:MUL_FLOAT({w = 1176260608}, {r = 1176260608}, 1124073472)
      e:MUL_FLOAT({w = 1176261632}, {r = 1176261632}, 1124073472)
      e:SUB_FLOAT({w = 1176262656}, 0.0, {r = 1176260608})
      e:SUB_FLOAT({w = 1176263680}, 0.0, {r = 1176261632})
      e:RAND_SIGN_FLOAT({w = 1176266752}, 0)
      e:RAND_SIGN_FLOAT({w = 1176267776}, 0)
      e:INIT_INTERP({w = 1176264704}, 42, 7, 0, {r = 1176260608}, {r = 1176262656}, {r = 1176266752}, {r = 1176267776})
      e:RAND_SIGN_FLOAT({w = 1176266752}, 0)
      e:RAND_SIGN_FLOAT({w = 1176267776}, 0)
      e:INIT_INTERP({w = 1176265728}, 42, 7, 0, {r = 1176261632}, {r = 1176263680}, {r = 1176266752}, {r = 1176267776})
      ::J556::
      e:SET_SHOOT_OFFSET({w = 1176264704}, {r = 1176265728}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 262150, 2, 1, 1176291328, {r = 1065353216}, 1176264704, {r = 1053364187}, 548)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 262150, 3, 1, 1176291328, {r = 1065353216}, 1176264704, {r = 1053364187}, 548)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 262150, 3, 1, 1176291328, {r = 1065353216}, 1176264704, {r = 1053364187}, 548)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 262150, 4, 1, 1176291328, {r = 1065353216}, 1176264704, {r = 1053364187}, 548)
      e:at(63)
      e:DEC_JUMP(60, -200, {r = 10012})
      if e:took_jump() then
        e:setClock(60)
        goto J556
      end
      e:at(73)
      e:UNIMP()
      e:END()
  end,

  [26] = function(e)
      e:at(0)
      e:RUN_EX_INS(11, 0)
      e:END_SPELLCARD()
      e:REMOVE_ALL_ENEMIES()
      e:SPAWN_ITEMS(10)
      e:SPAWN_POINT_ITEMS(5)
      e:SPAWN_ITEM(3)
      e:SET_BOSS(-1)
      e:DISABLE_MOVEMENT_BOUNDS()
      e:PLAY_SOUND(18)
      e:MOVE_POS_TIME(60, 4, -1023410176, 1107296256, 0)
      e:at(60)
      e:UNIMP()
      e:END()
  end,

  [27] = function(e)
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

  [28] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(48.0, 64.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(147)
      e:SET_MOVE_ANM(9896083, 9765014, 148)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_DEATH_TYPE(1)
      e:SET_BOSS(0)
      e:SET_NUM_BOSS_LIFE_MARKERS(0)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(29)
      e:SET_TIMER_CALLBACK_THRESHOLD(18000)
      e:SET_TIMER_CALLBACK_SUB(29)
      e:SET_POS(1128267776, -1040187392, 0)
      e:MOVE_POS_TIME(150, 4, 1128267776, 1121976320, 0)
      e:SET_INTERRUPT(29, 0)
      ::J316::
      e:at(10000)
      e:JUMP(0, 0)
      e:setClock(0)
      goto J316
      e:at(10060)
      e:UNIMP()
      e:END()
  end,

  [29] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_LIFE(21000)
      e:SET_NUM_BOSS_LIFE_MARKERS(4)
      e:SET_LIFE_CALLBACK(0, 2100, 43)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(34)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(43)
      e:SET_ANM(147)
      e:SET_MOVE_ANM(9896083, 9765014, 148)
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
      e:SET_BULLET_SOUND(25, -1)
      ::J532::
      e:SUB_CALL(30)
      e:at(160)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:SUB_CALL(31)
      e:at(260)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:SET_INT({w = 10037}, 8)
      e:SET_INT({w = 10038}, 12)
      e:SUB_CALL(2)
      e:SUB_CALL(33)
      e:SUB_CALL(32)
      e:SUB_CALL(33)
      e:SUB_CALL(32)
      e:at(360)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:INC({w = 10015})
      e:at(460)
      e:JUMP(60, -324)
      e:setClock(60)
      goto J532
      e:END()
  end,

  [30] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, 15)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176281088}, 1.5707963705062866)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176281088}, 1.5707963705062866)
      e:op(0x01, 'SET_INT', {w = 10000}, 4)
      e:op(0x02, 'SET_INT', {w = 10000}, 8)
      e:op(0x04, 'SET_INT', {w = 10000}, 12)
      e:op(0x08, 'SET_INT', {w = 10000}, 16)
      e:SET_INT({w = 10001}, 0)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176271872}, 1045220557)
      e:op(0x01, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 1.600000023841858)
      e:op(0x02, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 1.7999999523162842)
      e:op(0x04, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 1.7999999523162842)
      e:op(0x08, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.0999999046325684)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176262656}, 0.5)
      ::J312::
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524290, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1048971922}, 517)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524290, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1045854032}, 517)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524290, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1044975579}, 517)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524290, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1044200473}, 517)
      e:at(2)
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176261632}, 1115684864)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SPAWN_BULLET_PATTERN_RING_ABS(393223, 6, 1, 1176263680, {r = 1065353216}, 1176261632, {r = 1050728828}, 5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.20943951606750488)
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, 0.20943951606750488)
      e:INC({w = 10001})
      e:JUMP_IF_GEQ_FLOAT({r = 1176283136}, 64.0, 2, 96)
      if e:took_jump() then
        e:setClock(2)
        goto J828
      end
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SPAWN_BULLET_PATTERN_RING_ABS(131074, 16, 1, 1082130432, 1065353216, 1176317952, {r = 1025563004}, 0)
      ::J828::
      e:at(4)
      e:DEC_JUMP(0, -516, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J312
      end
      e:SUB_RET()
      e:END()
  end,

  [31] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, 15)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176281088}, 1.5707963705062866)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176281088}, 1.5707963705062866)
      e:op(0x01, 'SET_INT', {w = 10000}, 4)
      e:op(0x02, 'SET_INT', {w = 10000}, 8)
      e:op(0x04, 'SET_INT', {w = 10000}, 12)
      e:op(0x08, 'SET_INT', {w = 10000}, 16)
      e:SET_INT({w = 10001}, 0)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176271872}, 1045220557)
      e:op(0x01, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.0)
      e:op(0x02, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.4000000953674316)
      e:op(0x04, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.799999952316284)
      e:op(0x08, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 3.0)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176262656}, 0.5)
      ::J312::
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1107296256)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851970, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1048971922}, 517)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851970, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1045854032}, 517)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851970, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1044975579}, 517)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851970, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176261632, {r = 1044200473}, 517)
      e:at(2)
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176261632}, 1098907648)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SPAWN_BULLET_PATTERN_RING_ABS(262151, 6, 1, 1176263680, {r = 1065353216}, 1176260608, {r = 1050728828}, 5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.20943951606750488)
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, 0.20943951606750488)
      e:INC({w = 10001})
      e:MOD({w = 10002}, {r = 10001}, 3)
      e:JUMP_IF_GEQ_FLOAT({r = 1176283136}, 64.0, 2, 96)
      if e:took_jump() then
        e:setClock(2)
        goto J852
      end
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(131074, 7, 1, 4.0, 1.0, 10060.0, {r = 1025563004}, 0)
      ::J852::
      e:at(4)
      e:DEC_JUMP(0, -540, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J312
      end
      e:SUB_RET()
      e:END()
  end,

  [32] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, 30)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176281088}, 1.5707963705062866)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176281088}, 1.5707963705062866)
      e:op(0x01, 'SET_INT', {w = 10000}, 6)
      e:op(0x02, 'SET_INT', {w = 10000}, 8)
      e:op(0x04, 'SET_INT', {w = 10000}, 12)
      e:op(0x08, 'SET_INT', {w = 10000}, 16)
      e:SET_INT({w = 10000}, 8)
      e:SET_INT({w = 10001}, 0)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176271872}, 1045220557)
      e:op(0x01, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.0)
      e:op(0x02, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.4000000953674316)
      e:op(0x04, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.799999952316284)
      e:op(0x08, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 3.0)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176262656}, 0.30000001192092896)
      ::J332::
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1115684864)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SUB_FLOAT({w = 1176264704}, {r = 1176260608}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176264704})
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(524290, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176264704, {r = 1044975579}, 517)
      e:at(2)
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1098907648)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176261632}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176265728})
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(393223, 5, 1, 1176263680, {r = 1065353216}, 1176265728, {r = 1050728828}, 5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.20943951606750488)
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, 0.20943951606750488)
      e:INC({w = 10001})
      e:MOD({w = 10002}, {r = 10001}, 3)
      e:JUMP_IF_GEQ_FLOAT({r = 1176283136}, 64.0, 2, 96)
      if e:took_jump() then
        e:setClock(2)
        goto J820
      end
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SPAWN_BULLET_PATTERN_RING_ABS(131075, 16, 1, 1082130432, 1065353216, 1176317952, {r = 1025563004}, 0)
      ::J820::
      e:at(4)
      e:DEC_JUMP(0, -488, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J332
      end
      e:SUB_RET()
      e:END()
  end,

  [33] = function(e)
      e:at(0)
      e:SET_INT({w = 10012}, 30)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176281088}, 1.5707963705062866)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176281088}, 1.5707963705062866)
      e:op(0x01, 'SET_INT', {w = 10000}, 6)
      e:op(0x02, 'SET_INT', {w = 10000}, 8)
      e:op(0x04, 'SET_INT', {w = 10000}, 12)
      e:op(0x08, 'SET_INT', {w = 10000}, 16)
      e:SET_INT({w = 10001}, 0)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176271872}, 1045220557)
      e:op(0x01, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 1.600000023841858)
      e:op(0x02, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 1.7999999523162842)
      e:op(0x04, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.0999999046325684)
      e:op(0x08, 'ADD_FLOAT', {w = 1176262656}, {r = 1176262656}, 2.4000000953674316)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176262656}, 0.10000000149011612)
      ::J312::
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1103101952)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SUB_FLOAT({w = 1176264704}, {r = 1176260608}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176264704})
      e:ADD_FLOAT({w = 1176265728}, {r = 1176261632}, 1.5707963705062866)
      e:NORMALIZE_ANGLE({w = 1176265728})
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(851970, 10000, {r = 1}, 1176262656, {r = 1065353216}, 1176265728, {r = 1044975579}, 517)
      e:at(2)
      e:VEC_FROM_ANGLE_MAG({w = 1176330240}, {r = 1176331264}, {r = 1176260608}, 1119879168)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(262151, 5, 1, 1176263680, {r = 1065353216}, 1176264704, {r = 1050728828}, 5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.20943951606750488)
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, 0.20943951606750488)
      e:INC({w = 10001})
      e:MOD({w = 10002}, {r = 10001}, 3)
      e:JUMP_IF_GEQ_FLOAT({r = 1176283136}, 64.0, 2, 96)
      if e:took_jump() then
        e:setClock(2)
        goto J800
      end
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(131074, 7, 1, 4.0, 1.0, 10060.0, {r = 1025563004}, 0)
      ::J800::
      e:at(4)
      e:DEC_JUMP(0, -488, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J312
      end
      e:SUB_RET()
      e:END()
  end,

  [34] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:END_SPELLCARD()
      e:SPAWN_ITEMS(8)
      e:SPAWN_POINT_ITEMS(6)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(300)
      e:SET_LIFE(32000)
      e:SET_NUM_BOSS_LIFE_MARKERS(3)
      e:SET_LIFE_CALLBACK(0, 3000, 50)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(36)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(50)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 12)
      e:SUB_CALL(2)
      e:SET_SCRIPT_WAIT_TIME(2)
      e:SET_INT({w = 10037}, 30)
      e:SET_INT({w = 10038}, 12)
      e:SUB_CALL(2)
      e:at(30)
      e:SET_SUB_ANM(0, 153)
      e:SET_ANM(147)
      e:at(45)
      e:RUN_EX_INS(15, 60)
      e:PLAY_SOUND(15)
      e:at(105)
      e:SET_GRAZE_SIZE(1135738880, 1107296256, 1107296256)
      e:at(165)
      e:SET_INT({w = 10015}, 0)
      e:SET_BULLET_SOUND(9, -1)
      e:SET_INT({w = 10001}, 0)
      e:op(0x01, 'SET_PERIODIC_CALLBACK', 13, 35)
      e:op(0x0e, 'SET_PERIODIC_CALLBACK', 11, 35)
      e:SET_INT({w = 10000}, 120)
      ::J680::
      e:SET_WAIT_TIMER({w = 10000})
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 3, 1, 2.4000000953674316, 1.0, 0.0, 0.39269909262657166, 4)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 9, 1, 2.799999952316284, 1.0, 0.0, 0.20943951606750488, 4)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 11, 1, 3.0, 1.0, 0.0, 0.19634954631328583, 4)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 13, 1, 3.200000047683716, 1.0, 0.0, 0.18479956686496735, 4)
      e:PLAY_SOUND(7)
      e:JUMP_IF_LEQ({r = 10000}, 60, 165, 52)
      if e:took_jump() then
        e:setClock(165)
        goto J940
      end
      e:SUB({w = 10000}, {r = 10000}, 5)
      ::J940::
      e:INC({w = 10015})
      e:JUMP(165, -276)
      e:setClock(165)
      goto J680
      e:END()
  end,

  [35] = function(e)
      e:at(0)
      e:RAND_FLOAT_ADD({w = 1176330240}, 1135607808, -1020264448)
      e:RAND_FLOAT_ADD({w = 1176331264}, 1111490560, -1044381696)
      e:SET_SHOOT_OFFSET({w = 1176330240}, {r = 1176331264}, 0)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(262147, 3, 1, 1.0, 1.0, 0.0, 0.5235987901687622, 516)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 0, 0)
      e:INIT_BULLET_CMD(1, 32, 0, 60, -1, 1008981770, 1020688208)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(65539, 3, 1, 1.0, 1.0, 0.0, 0.5235987901687622, 36)
      e:INIT_BULLET_CMD(1, 32, 0, 60, -1, 1008981770, -1126795440)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(65539, 3, 1, 1.0, 1.0, 0.0, 0.5235987901687622, 36)
      e:INC({w = 10001})
      e:SUB_RET()
      e:END()
  end,

  [36] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:END_SPELLCARD()
      e:SPAWN_ITEMS(8)
      e:SPAWN_POINT_ITEMS(6)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(300)
      e:SET_SCRIPT_WAIT_TIME(3)
      e:SET_LIFE(32000)
      e:SET_NUM_BOSS_LIFE_MARKERS(2)
      e:SET_LIFE_CALLBACK(0, 3000, 52)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(38)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(52)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:at(60)
      e:SET_INT({w = 10015}, 0)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_INT({w = 10001}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      e:SET_FLOAT({w = 1176262656}, 0.0)
      e:SET_FLOAT({w = 1176263680}, 0.0)
      e:SET_FLOAT({w = 1176264704}, 0.0)
      e:SET_FLOAT({w = 1176265728}, 0.0)
      e:SET_PERIODIC_CALLBACK(11, 37)
      e:SET_INT({w = 10000}, 200)
      ::J572::
      e:SET_WAIT_TIMER({w = 10000})
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 5, 1, 0.800000011920929, 1.0, 0.0, 0.39269909262657166, 2)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 9, 1, 0.800000011920929, 1.0, 0.0, 0.2617993950843811, 2)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 11, 1, 1.0, 1.0, 0.0, 0.22439947724342346, 2)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_AIMED', 65546, 11, 1, 1.2000000476837158, 1.0, 0.0, 0.19634954631328583, 2)
      e:PLAY_SOUND(7)
      e:JUMP_IF_LEQ({r = 10000}, 80, 60, 52)
      if e:took_jump() then
        e:setClock(60)
        goto J856
      end
      e:SUB({w = 10000}, {r = 10000}, 5)
      ::J856::
      e:INC({w = 10015})
      e:JUMP(60, -300)
      e:setClock(60)
      goto J572
      e:END()
  end,

  [37] = function(e)
      e:at(0)
      e:ADD({w = 10002}, {r = 10001}, 0)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:op(0x01, 'SET_FLOAT', {w = 1176293376}, 1.7999999523162842)
      e:op(0x02, 'SET_FLOAT', {w = 1176293376}, 2.0)
      e:op(0x04, 'SET_FLOAT', {w = 1176293376}, 2.200000047683716)
      e:op(0x08, 'SET_FLOAT', {w = 1176293376}, 2.5)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 268)
      if e:took_jump() then
        e:setClock(0)
        goto J396
      end
      e:SET_SHOOT_OFFSET(1124073472, -1048576000, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176260608})
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 3, 1, 1176293376, {r = 1065353216}, 1061752795, 1057360530, 546)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 3, 1, 1176293376, {r = 1065353216}, 1061752795, 1057360530, 546)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 5, 1, 1176293376, {r = 1065353216}, 1061752795, 1057360530, 546)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 7, 1, 1176293376, {r = 1065353216}, 1061752795, 1057360530, 546)
      ::J396::
      e:ADD({w = 10002}, {r = 10001}, 2)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J580
      end
      e:SET_SHOOT_OFFSET(1119879168, 0, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176261632})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1066847204, 1057360530, 546)
      ::J580::
      e:ADD({w = 10002}, {r = 10001}, 4)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J764
      end
      e:SET_SHOOT_OFFSET(1115684864, 1098907648, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176262656})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1070141403, 1057360530, 546)
      ::J764::
      e:ADD({w = 10002}, {r = 10001}, 6)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 268)
      if e:took_jump() then
        e:setClock(0)
        goto J1080
      end
      e:SET_SHOOT_OFFSET(-1023410176, -1048576000, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176263680})
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 3, 1, 1176293376, {r = 1065353216}, 1075235812, 1057360530, 546)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 3, 1, 1176293376, {r = 1065353216}, 1075235812, 1057360530, 546)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 5, 1, 1176293376, {r = 1065353216}, 1075235812, 1057360530, 546)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 262153, 7, 1, 1176293376, {r = 1065353216}, 1075235812, 1057360530, 546)
      ::J1080::
      e:ADD({w = 10002}, {r = 10001}, 1)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J1264
      end
      e:SET_SHOOT_OFFSET(-1027604480, 0, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176264704})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1073435601, 1057360530, 546)
      ::J1264::
      e:ADD({w = 10002}, {r = 10001}, 7)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J1448
      end
      e:SET_SHOOT_OFFSET(-1031798784, 1098907648, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176265728})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1070141403, 1057360530, 546)
      ::J1448::
      e:ADD({w = 10002}, {r = 10001}, 3)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J1632
      end
      e:SET_SHOOT_OFFSET(1126170624, 0, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176266752})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1070141403, 1057360530, 546)
      ::J1632::
      e:ADD({w = 10002}, {r = 10001}, 5)
      e:MOD({w = 10003}, {r = 10002}, 8)
      e:JUMP_IF_GEQ({r = 10003}, 4, 0, 136)
      if e:took_jump() then
        e:setClock(0)
        goto J1816
      end
      e:SET_SHOOT_OFFSET(-1021313024, 0, 0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, -2147483648, {r = 1176267776})
      e:SPAWN_BULLET_PATTERN_RING_ABS(262153, 3, 1, 1176293376, {r = 1065353216}, 1070141403, 1057360530, 546)
      ::J1816::
      e:JUMP_IF_GEQ({r = 10001}, 20, 0, 48)
      if e:took_jump() then
        e:setClock(0)
        goto J1864
      end
      e:JUMP(0, 664)
      e:setClock(0)
      goto J2508
      ::J1864::
      e:JUMP_IF_GEQ({r = 10001}, 40, 0, 240)
      if e:took_jump() then
        e:setClock(0)
        goto J2104
      end
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176263680}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176264704}, {r = 1176264704}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176266752}, {r = 1176266752}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176267776}, {r = 1176267776}, 0.0004908738774247468)
      e:JUMP(0, 424)
      e:setClock(0)
      goto J2508
      ::J2104::
      e:JUMP_IF_GEQ({r = 10001}, 60, 0, 48)
      if e:took_jump() then
        e:setClock(0)
        goto J2152
      end
      e:JUMP(0, 376)
      e:setClock(0)
      goto J2508
      ::J2152::
      e:JUMP_IF_GEQ({r = 10001}, 100, 0, 144)
      if e:took_jump() then
        e:setClock(0)
        goto J2296
      end
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176263680}, {r = 1176263680}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176262656}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.0004908738774247468)
      e:JUMP(0, 232)
      e:setClock(0)
      goto J2508
      ::J2296::
      e:JUMP_IF_GEQ({r = 10001}, 120, 0, 192)
      if e:took_jump() then
        e:setClock(0)
        goto J2488
      end
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176263680}, {r = 1176263680}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, 0.0004908738774247468)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, 0.0004908738774247468)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.0004908738774247468)
      e:JUMP(0, 40)
      e:setClock(0)
      goto J2508
      ::J2488::
      e:SET_INT({w = 10001}, 0)
      ::J2508::
      e:INC({w = 10001})
      e:SUB_RET()
      e:END()
  end,

  [38] = function(e)
      e:at(0)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_HAS_CONTACT_HITBOX(1)
      e:END_SPELLCARD()
      e:SET_SUB_ANM(0, -1)
      e:SET_GRAZE_SIZE(0, 0, 0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_SCRIPT_WAIT_TIME(4)
      e:SPAWN_ITEMS(8)
      e:SPAWN_POINT_ITEMS(6)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_INVINCIBILITY_TIMER(300)
      e:SET_LIFE(22000)
      e:SET_NUM_BOSS_LIFE_MARKERS(1)
      e:SET_LIFE_CALLBACK(0, 2200, 55)
      e:SET_BOSS_HEALTH(0, 0, {r = 10066}, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(58)
      e:SET_TIMER_CALLBACK_THRESHOLD(3600)
      e:SET_TIMER_CALLBACK_SUB(55)
      e:SET_MOVEMENT_BOUNDS(1107296256, 1111490560, 1135607808, 1124073472)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:at(180)
      e:SET_INT({w = 10015}, 0)
      e:SET_BULLET_SOUND(7, -1)
      e:SET_INT({w = 10001}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      e:SET_FLOAT({w = 1176262656}, 0.0)
      e:SET_FLOAT({w = 1176263680}, 0.0)
      e:SET_FLOAT({w = 1176264704}, 0.0)
      e:SET_FLOAT({w = 1176265728}, 0.0)
      e:SET_INT({w = 10000}, 200)
      ::J620::
      e:op(0x01, 'SET_FLOAT', {w = 1176267776}, 3.5)
      e:op(0x02, 'SET_FLOAT', {w = 1176267776}, 3.799999952316284)
      e:op(0x04, 'SET_FLOAT', {w = 1176267776}, 3.799999952316284)
      e:op(0x08, 'SET_FLOAT', {w = 1176267776}, 4.099999904632568)
      e:SET_PERIODIC_CALLBACK(8, 39)
      e:at(200)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 1, 1070386381, 1065353216, 1176317952, {r = 1057360530}, 512)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 2, 1074580685, 1065353216, 1176317952, {r = 0}, 512)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 3, 1077097267, 1065353216, 1176317952, {r = 0}, 512)
      e:at(260)
      e:SET_PERIODIC_CALLBACK(8, 40)
      e:at(280)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 1, 1070386381, 1065353216, 1176317952, {r = 1057360530}, 512)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 2, 1074580685, 1065353216, 1176317952, {r = 0}, 512)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 3, 1077097267, 1065353216, 1176317952, {r = 0}, 512)
      e:at(340)
      e:SET_PERIODIC_CALLBACK(8, 41)
      e:at(360)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 1, 1070386381, 1065353216, 1176317952, {r = 1057360530}, 512)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 2, 1074580685, 1065353216, 1176317952, {r = 0}, 512)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 3, 1077097267, 1065353216, 1176317952, {r = 0}, 512)
      e:at(420)
      e:SET_PERIODIC_CALLBACK(8, 42)
      e:at(440)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 1, 1070386381, 1065353216, 1176317952, {r = 1057360530}, 512)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 2, 1074580685, 1065353216, 1176317952, {r = 0}, 512)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 327688, 32, 3, 1077097267, 1065353216, 1176317952, {r = 0}, 512)
      e:at(520)
      e:JUMP(180, -896)
      e:setClock(180)
      goto J620
      e:END()
  end,

  [39] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 0, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(393222, 2, 1, 10011.0, {r = 1065353216}, 0.0, 0.7853981852531433, 658)
      e:SUB_RET()
      e:END()
  end,

  [40] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 1053364187, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, -0.39269909262657166, 0.7853981852531433, 658)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, -1094119461, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, 0.39269909262657166, 0.7853981852531433, 146)
      e:SUB_RET()
      e:END()
  end,

  [41] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 0, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(393222, 2, 1, 10011.0, {r = 1065353216}, 0.0, 1.5707963705062866, 658)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 1057360530, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655366, 2, 1, 10011.0, {r = 1065353216}, -0.39269909262657166, 0.7853981852531433, 146)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, -1090123118, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(655366, 2, 1, 10011.0, {r = 1065353216}, 0.39269909262657166, 0.7853981852531433, 146)
      e:SUB_RET()
      e:END()
  end,

  [42] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 1061752795, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, -0.39269909262657166, 0.7853981852531433, 658)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, -1085730853, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, 0.39269909262657166, 0.7853981852531433, 146)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, 1048971922, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, -1.1780972480773926, 0.7853981852531433, 146)
      e:INIT_BULLET_CMD(0, 128, 0, 60, 1, -1098511726, 1036831949)
      e:INIT_BULLET_CMD(1, 16, 0, 80, -1, 1025222115, -998653952)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(524294, 2, 1, 10011.0, {r = 1065353216}, 1.1780972480773926, 0.7853981852531433, 146)
      e:SUB_RET()
      e:END()
  end,

  [43] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 64.0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J368
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6029315, 388102460, -113451221, 388058659, 422086538, 1277720104, 1126698024, 730274343, -1431655716, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1332
      ::J368::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J696
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6094851, 388102460, -113451221, 388058659, -1037727862, 730297639, -1431655716, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1332
      ::J696::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1024
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6160387, 388102460, -113451221, 388058659, 322537354, 19405116, 730272569, -1431655716, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1332
      ::J1024::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1332
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6225923, 388102460, -113451221, 388058659, 52725642, 730323258, -1431655716, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1332::
      e:SET_INVINCIBILITY_TIMER(300)
      e:SET_ANM(147)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1124073472)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:SET_BULLET_SOUND(7, -1)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1116471296, 0)
      e:SET_INT({w = 10015}, 0)
      ::J1560::
      e:SET_FLOAT({w = 1176260608}, -1.5707963705062866)
      e:SET_FLOAT({w = 1176263680}, 0.0)
      e:SET_PERIODIC_CALLBACK(9, 44)
      e:at(510)
      e:SUB_CALL(48)
      e:INC({w = 10015})
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176263680}, -1.5707963705062866)
      e:SET_PERIODIC_CALLBACK(9, 46)
      e:at(540)
      e:SUB_CALL(49)
      e:INC({w = 10015})
      e:JUMP(480, -184)
      e:setClock(480)
      goto J1560
      e:END()
  end,

  [44] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:INIT_BULLET_CMD(0, 8192, 0, 120, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(1, 32, 1, 30, -1, -1123514231, -1118406832)
      e:INIT_BULLET_CMD(2, 32, 0, 20, -1, -1119040307, 1029076816)
      e:INIT_BULLET_CMD(3, 32, 0, 20, -1, 0, -1113532036)
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1080872141)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1082130432)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1082549862)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 5, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 4, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 2, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 3, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 2, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:JUMP_IF_LT({r = 10016}, 2, 0, 84)
      if e:took_jump() then
        e:setClock(0)
        goto J616
      end
      e:SUB_FLOAT({w = 1176263680}, 3.1415927410125732, {r = 1176260608})
      e:NORMALIZE_ANGLE({w = 1176263680})
      e:SUB_CALL(47)
      ::J616::
      e:RAND_FLOAT_ADD({w = 1176261632}, 1025563004, 1025563004)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:SUB_RET()
      e:END()
  end,

  [45] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:INIT_BULLET_CMD(0, 8192, 0, 120, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(1, 32, 1, 30, -1, -1123514231, -1118406832)
      e:INIT_BULLET_CMD(2, 32, 0, 20, -1, -1119040307, 1029076816)
      e:INIT_BULLET_CMD(3, 32, 0, 20, -1, 0, -1113532036)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1050253722, 1080872141)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 5, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 4, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 2, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 851974, 2, 1, 1176262656, {r = 1065353216}, 1176260608, {r = 1057360530}, 8736)
      e:RAND_FLOAT_ADD({w = 1176261632}, 1025563004, 1025563004)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:SUB_RET()
      e:END()
  end,

  [46] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:INIT_BULLET_CMD(0, 8192, 0, 120, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(1, 32, 1, 30, -1, -1123514231, 1029076816)
      e:INIT_BULLET_CMD(2, 32, 0, 20, -1, -1119040307, -1118406832)
      e:INIT_BULLET_CMD(3, 32, 0, 20, -1, 0, 1033951612)
      e:op(0x03, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1080872141)
      e:op(0x04, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1082130432)
      e:op(0x08, 'RAND_FLOAT_ADD', {w = 1176262656}, 1050253722, 1082549862)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 5, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 4, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 2, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 3, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 2, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:JUMP_IF_LT({r = 10016}, 2, 0, 84)
      if e:took_jump() then
        e:setClock(0)
        goto J616
      end
      e:SUB_FLOAT({w = 1176260608}, 3.1415927410125732, {r = 1176263680})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SUB_CALL(45)
      ::J616::
      e:RAND_FLOAT_ADD({w = 1176261632}, 1025563004, 1025563004)
      e:ADD_FLOAT({w = 1176263680}, {r = 1176263680}, {r = 1176261632})
      e:SUB_RET()
      e:END()
  end,

  [47] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:INIT_BULLET_CMD(0, 8192, 0, 120, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(1, 32, 1, 30, -1, -1123514231, 1029076816)
      e:INIT_BULLET_CMD(2, 32, 0, 20, -1, -1119040307, -1118406832)
      e:INIT_BULLET_CMD(3, 32, 0, 20, -1, 0, 1033951612)
      e:RAND_FLOAT_ADD({w = 1176262656}, 1050253722, 1080872141)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 5, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x03, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 4, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 2, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 524294, 1, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 655366, 2, 1, 1176262656, {r = 1065353216}, 1176263680, {r = 1057360530}, 8736)
      e:RAND_FLOAT_ADD({w = 1176261632}, 1025563004, 1025563004)
      e:ADD_FLOAT({w = 1176263680}, {r = 1176263680}, {r = 1176261632})
      e:SUB_RET()
      e:END()
  end,

  [48] = function(e)
      e:at(0)
      e:PLAY_SOUND(13)
      e:SET_LASER_IDX(0)
      e:SPAWN_LASER_PATTERN_FIXED(131073, -1068953637, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 270, 30, 100, 20, 4)
      e:SET_LASER_IDX(1)
      e:SPAWN_LASER_PATTERN_FIXED(131073, -1068953637, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 280, 30, 100, 20, 4)
      e:SET_LASER_IDX(2)
      e:SPAWN_LASER_PATTERN_FIXED(131073, -1068953637, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 290, 30, 100, 20, 4)
      e:SET_LASER_IDX(3)
      e:SPAWN_LASER_PATTERN_FIXED(131073, -1068953637, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 300, 30, 100, 20, 4)
      e:SET_LASER_IDX(4)
      e:SPAWN_LASER_PATTERN_FIXED(131073, -1068953637, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 310, 30, 100, 20, 4)
      e:MUL_FLOAT({w = 1176265728}, {r = 1176271872}, 1032194706)
      e:op(0x0e, 'ADD_FLOAT', {w = 1176265728}, {r = 1176265728}, 1.5707963705062866)
      e:op(0x01, 'ADD_FLOAT', {w = 1176265728}, {r = 1176265728}, 0.7853981852531433)
      e:at(120)
      e:INIT_INTERP({w = 1176260608}, 300, 0, 5, -1068953637, {r = 1176265728}, 0, 0)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176261632}, 300, 0, 5, -1068953637, {r = 1176265728}, 0, 0)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176262656}, 300, 0, 5, -1068953637, {r = 1176265728}, 0, 0)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176263680}, 300, 0, 5, -1068953637, {r = 1176265728}, 0, 0)
      e:SUB_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176264704}, 300, 0, 5, -1068953637, {r = 1176265728}, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -3.1415927410125732)
      e:SET_FLOAT({w = 1176261632}, -3.1415927410125732)
      e:SET_FLOAT({w = 1176262656}, -3.1415927410125732)
      e:SET_FLOAT({w = 1176263680}, -3.1415927410125732)
      e:SET_FLOAT({w = 1176264704}, -3.1415927410125732)
      e:SET_INT({w = 10012}, 300)
      ::J924::
      e:SET_LASER_ANGLE(0, {r = 1176260608})
      e:SET_LASER_ANGLE(1, {r = 1176261632})
      e:SET_LASER_ANGLE(2, {r = 1176262656})
      e:SET_LASER_ANGLE(3, {r = 1176263680})
      e:SET_LASER_ANGLE(4, {r = 1176264704})
      e:at(121)
      e:DEC_JUMP(120, -100, {r = 10012})
      if e:took_jump() then
        e:setClock(120)
        goto J924
      end
      e:SUB_RET()
      e:END()
  end,

  [49] = function(e)
      e:at(0)
      e:PLAY_SOUND(13)
      e:SET_LASER_IDX(0)
      e:SPAWN_LASER_PATTERN_FIXED(262145, 0, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 270, 30, 100, 20, 4)
      e:SET_LASER_IDX(1)
      e:SPAWN_LASER_PATTERN_FIXED(262145, 0, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 280, 30, 100, 20, 4)
      e:SET_LASER_IDX(2)
      e:SPAWN_LASER_PATTERN_FIXED(262145, 0, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 290, 30, 100, 20, 4)
      e:SET_LASER_IDX(3)
      e:SPAWN_LASER_PATTERN_FIXED(262145, 0, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 300, 30, 100, 20, 4)
      e:SET_LASER_IDX(4)
      e:SPAWN_LASER_PATTERN_FIXED(262145, 0, 0, 1103101952, 1141309440, 1141309440, 1107296256, 120, 310, 30, 100, 20, 4)
      e:MUL_FLOAT({w = 1176265728}, {r = 1176271872}, -1115288942)
      e:op(0x0e, 'ADD_FLOAT', {w = 1176265728}, {r = 1176265728}, -4.71238899230957)
      e:op(0x01, 'ADD_FLOAT', {w = 1176265728}, {r = 1176265728}, -3.9269907474517822)
      e:at(120)
      e:INIT_INTERP({w = 1176260608}, 300, 0, 5, 0, {r = 1176265728}, 0, 0)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176261632}, 300, 0, 5, 0, {r = 1176265728}, 0, 0)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176262656}, 300, 0, 5, 0, {r = 1176265728}, 0, 0)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176263680}, 300, 0, 5, 0, {r = 1176265728}, 0, 0)
      e:ADD_FLOAT({w = 1176265728}, {r = 1176265728}, 0.19634954631328583)
      e:INIT_INTERP({w = 1176264704}, 300, 0, 5, 0, {r = 1176265728}, 0, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      e:SET_FLOAT({w = 1176262656}, 0.0)
      e:SET_FLOAT({w = 1176263680}, 0.0)
      e:SET_FLOAT({w = 1176264704}, 0.0)
      e:SET_INT({w = 10012}, 300)
      ::J924::
      e:SET_LASER_ANGLE(0, {r = 1176260608})
      e:SET_LASER_ANGLE(1, {r = 1176261632})
      e:SET_LASER_ANGLE(2, {r = 1176262656})
      e:SET_LASER_ANGLE(3, {r = 1176263680})
      e:SET_LASER_ANGLE(4, {r = 1176264704})
      e:at(121)
      e:DEC_JUMP(120, -100, {r = 10012})
      if e:took_jump() then
        e:setClock(120)
        goto J924
      end
      e:SUB_RET()
      e:END()
  end,

  [50] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 112.0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J368
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6291459, 994048316, 473620267, -515934172, 1713925948, -2020985027, -869132981, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1332
      ::J368::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J696
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6356995, 994048316, 473620267, -515934172, 1713925948, -2020985027, 456665636, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1332
      ::J696::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1024
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6422531, 994048316, 473620267, -515934172, 1713925948, -2020985027, 1126395705, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1332
      ::J1024::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1332
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6488067, 994048316, 473620267, -515934172, 1713925948, -2020985027, 18950204, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1332::
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_ANM(147)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1124073472)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:SET_INT({w = 10015}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10002}, 0)
      e:SET_INT({w = 10003}, 0)
      e:SET_INT({w = 10013}, 0)
      e:SET_PERIODIC_CALLBACK(3, 51)
      ::J1640::
      e:INC({w = 10015})
      e:at(780)
      e:JUMP(480, -16)
      e:setClock(480)
      goto J1640
      e:END()
  end,

  [51] = function(e)
      e:at(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:INC({w = 10000})
      e:MOD({w = 10001}, {r = 10000}, 4)
      e:SET_BULLET_SOUND(7, -1)
      e:JUMP_IF_NEQ({r = 10001}, 0, 0, 92)
      if e:took_jump() then
        e:setClock(0)
        goto J188
      end
      e:SPAWN_BULLET_PATTERN_RING_ABS(262152, 4, 1, 1068708659, 1065353216, 1176260608, {r = 1057360530}, 512)
      e:JUMP(0, 1032)
      e:setClock(0)
      goto J1200
      ::J188::
      e:JUMP_IF_NEQ({r = 10001}, 1, 0, 768)
      if e:took_jump() then
        e:setClock(0)
        goto J956
      end
      e:INC({w = 10003})
      e:INC({w = 10013})
      e:SET_BULLET_SOUND(7, 25)
      e:JUMP_IF_LT({r = 10013}, 16, 0, 668)
      if e:took_jump() then
        e:setClock(0)
        goto J936
      end
      e:MOD({w = 10003}, {r = 10003}, 8)
      e:op(0x01, 'SET_INT', {w = 10012}, 2)
      e:op(0x02, 'SET_INT', {w = 10012}, 5)
      e:op(0x04, 'SET_INT', {w = 10012}, 6)
      e:op(0x08, 'SET_INT', {w = 10012}, 7)
      e:JUMP_IF_GEQ({r = 10003}, {r = 10012}, 0, 536)
      if e:took_jump() then
        e:setClock(0)
        goto J936
      end
      e:JUMP_IF_NEQ({r = 10016}, 0, 0, 88)
      if e:took_jump() then
        e:setClock(0)
        goto J516
      end
      e:INIT_BULLET_CMD(0, 128, 0, 100, 1, 0, 1073741824)
      e:JUMP(0, 264)
      e:setClock(0)
      goto J760
      ::J516::
      e:JUMP_IF_NEQ({r = 10016}, 1, 0, 88)
      if e:took_jump() then
        e:setClock(0)
        goto J604
      end
      e:INIT_BULLET_CMD(0, 128, 0, 100, 1, 0, 1075419546)
      e:JUMP(0, 176)
      e:setClock(0)
      goto J760
      ::J604::
      e:JUMP_IF_NEQ({r = 10016}, 2, 0, 88)
      if e:took_jump() then
        e:setClock(0)
        goto J692
      end
      e:INIT_BULLET_CMD(0, 128, 0, 100, 1, 0, 1077097267)
      e:JUMP(0, 88)
      e:setClock(0)
      goto J760
      ::J692::
      e:JUMP_IF_NEQ({r = 10016}, 3, 0, 68)
      if e:took_jump() then
        e:setClock(0)
        goto J760
      end
      e:INIT_BULLET_CMD(0, 128, 0, 100, 1, 0, 1077936128)
      ::J760::
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 65546, 1, 1, 1079613850, 1065353216, 1176260608, {r = 1057360530}, 644)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 65546, 1, 1, 1079613850, 1065353216, 1176260608, {r = 1057360530}, 644)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 65546, 1, 1, 1080872141, 1065353216, 1176260608, {r = 1057360530}, 644)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 65546, 1, 1, 1080872141, 1065353216, 1176260608, {r = 1057360530}, 644)
      ::J936::
      e:JUMP(0, 264)
      e:setClock(0)
      goto J1200
      ::J956::
      e:JUMP_IF_NEQ({r = 10001}, 2, 0, 132)
      if e:took_jump() then
        e:setClock(0)
        goto J1088
      end
      e:INIT_BULLET_CMD(0, 64, 0, 100, 1, 1070141403, 1066192077)
      e:SPAWN_BULLET_PATTERN_RING_ABS(196616, 2, 1, 1078774989, 1065353216, 1176260608, {r = 1057360530}, 576)
      e:JUMP(0, 132)
      e:setClock(0)
      goto J1200
      ::J1088::
      e:JUMP_IF_NEQ({r = 10001}, 3, 0, 112)
      if e:took_jump() then
        e:setClock(0)
        goto J1200
      end
      e:INIT_BULLET_CMD(0, 64, 0, 100, 1, -1077342245, 1066192077)
      e:SPAWN_BULLET_PATTERN_RING_ABS(131080, 2, 1, 1077936128, 1065353216, 1176260608, {r = 1057360530}, 576)
      ::J1200::
      e:INC({w = 10002})
      e:MOD({w = 10001}, {r = 10002}, 600)
      e:JUMP_IF_GEQ({r = 10001}, 300, 0, 72)
      if e:took_jump() then
        e:setClock(0)
        goto J1312
      end
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.04759988933801651)
      e:JUMP(0, 44)
      e:setClock(0)
      goto J1336
      ::J1312::
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.04759988933801651)
      ::J1336::
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SUB_RET()
      e:END()
  end,

  [52] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 112.0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J368
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6553603, 1178432035, -114696405, -232132309, -987116247, -567675863, -383179991, -1431643093, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1332
      ::J368::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J696
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6619139, 1178432035, -232136917, 657007913, -819334869, 556394793, -198589143, 589946409, -601102039, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1332
      ::J696::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1024
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6684675, 1178432035, -869671125, -248780759, 556391465, -819334869, -1037440983, -198589143, 589946409, -601102039, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1332
      ::J1024::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1332
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6750211, 1178432035, -987111637, -567675863, -383179991, -399913943, -248831703, 757726505, -601147095, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1332::
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_ANM(147)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1124073472)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:SET_BULLET_SOUND(7, -1)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:SET_INT({w = 10015}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10002}, 0)
      e:INIT_BULLET_CMD(0, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:at(540)
      e:OP0()
      ::J1652::
      e:SPAWN_BULLET_PATTERN_RING_ABS(262152, 8, 1, 1056964608, 1065353216, 1176260608, {r = 1057360530}, 12804)
      e:SET_INT({w = 10012}, 8)
      ::J1716::
      e:RUN_EX_INS(16, 0)
      e:at(550)
      e:DEC_JUMP(540, -20, {r = 10012})
      if e:took_jump() then
        e:setClock(540)
        goto J1716
      end
      e:RUN_EX_INS(17, 0)
      e:SET_FLOAT({w = 1176264704}, {r = 1176317952})
      e:SET_INT({w = 10002}, 60)
      e:SET_PERIODIC_CALLBACK({w = 10002}, 54)
      e:SET_FLOAT({w = 1176261632}, 0.75)
      ::J1860::
      e:SET_INT({w = 10012}, 12)
      ::J1880::
      e:RUN_EX_INS(18, 0)
      e:at(560)
      e:DEC_JUMP(550, -20, {r = 10012})
      if e:took_jump() then
        e:setClock(550)
        goto J1880
      end
      e:JUMP_IF_GEQ_FLOAT({r = 1176261632}, 2.0, 560, 52)
      if e:took_jump() then
        e:setClock(560)
        goto J1976
      end
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, 0.25)
      ::J1976::
      e:SET_INT({w = 10012}, 8)
      ::J1996::
      e:RUN_EX_INS(18, 0)
      e:JUMP_IF_NEQ({r = 10000}, 0, 560, 48)
      if e:took_jump() then
        e:setClock(560)
        goto J2064
      end
      e:JUMP(540, -392)
      e:setClock(540)
      goto J1652
      ::J2064::
      e:at(570)
      e:DEC_JUMP(560, -68, {r = 10012})
      if e:took_jump() then
        e:setClock(560)
        goto J1996
      end
      e:RUN_EX_INS(17, 0)
      e:JUMP_IF_LEQ({r = 10002}, 40, 570, 72)
      if e:took_jump() then
        e:setClock(570)
        goto J2180
      end
      e:SUB({w = 10002}, {r = 10002}, 4)
      e:SET_PERIODIC_CALLBACK({w = 10002}, 54)
      ::J2180::
      e:INC({w = 10015})
      e:JUMP(550, -336)
      e:setClock(550)
      goto J1860
      e:END()
  end,

  [53] = function(e)
      e:at(0)
      e:SET_ANM(12)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:SET_VM_AUTO_ROTATE(1)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_PROJECTILE(1)
      e:SET_IS_HITTABLE(0)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_TRAIL(25, 48, 16, 1)
      e:op(0x03, 'SET_FLOAT', {w = 1176264704}, 1.0)
      e:op(0x04, 'SET_FLOAT', {w = 1176264704}, 1.399999976158142)
      e:op(0x08, 'SET_FLOAT', {w = 1176264704}, 1.7999999523162842)
      e:MUL_FLOAT({w = 1176265728}, {r = 1176264704}, 1137180672)
      e:MUL_FLOAT({w = 1176266752}, {r = 1176264704}, 1120403456)
      e:COS({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176263680}, {r = 1176262656}, {r = 1176266752})
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176265728})
      e:INIT_INTERP({w = 1176274944}, 120, 7, 0, {r = 1176274944}, {r = 1176278016}, {r = 1176262656}, {r = 1176263680})
      e:SIN({w = 1176262656}, {r = 1176260608})
      e:MUL_FLOAT({w = 1176263680}, {r = 1176262656}, {r = 1176266752})
      e:MUL_FLOAT({w = 1176262656}, {r = 1176262656}, {r = 1176265728})
      e:INIT_INTERP({w = 1176275968}, 120, 7, 0, {r = 1176275968}, {r = 1176279040}, {r = 1176262656}, {r = 1176263680})
      e:at(120)
      e:OP0()
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 0, 1033951612)
      e:INIT_BULLET_CMD(1, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:SPAWN_BULLET_PATTERN_RING_ABS(262152, 1, 1, 1061997773, 1065353216, 1176267776, {r = 1057360530}, 12836)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 0, -1113532036)
      e:INIT_BULLET_CMD(1, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:SPAWN_BULLET_PATTERN_RING_ABS(196616, 1, 1, 1069211976, 1065353216, 1176267776, {r = 1057360530}, 12836)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 0, 1035457531)
      e:INIT_BULLET_CMD(1, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(131080, 2, 1, 1075419546, 1065353216, 1176267776, {r = 1044975579}, 12836)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 0, -1112026117)
      e:INIT_BULLET_CMD(1, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:SPAWN_BULLET_PATTERN_SPREAD_ABS(65544, 2, 1, 1078774989, 1065353216, 1176267776, {r = 1044975579}, 12836)
      e:UNIMP()
      e:END()
  end,

  [54] = function(e)
      e:at(0)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_RING_ABS', 196615, 12, 1, 1069547520, 1061997773, 1176264704, {r = 1044975579}, 512)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_RING_ABS', 196615, 18, 2, 1073741824, 1061997773, 1176264704, {r = 1044975579}, 512)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_RING_ABS', 196615, 18, 2, 1075838976, 1061997773, 1176264704, {r = 1044975579}, 512)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 196615, 18, 3, 1075838976, 1061997773, 1176264704, {r = 1044975579}, 512)
      e:ADD_FLOAT({w = 1176264704}, {r = 1176264704}, 0.02617993950843811)
      e:SUB_RET()
      e:END()
  end,

  [55] = function(e)
      e:at(0)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 112.0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 120, 328)
      if e:took_jump() then
        e:setClock(120)
        goto J368
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6815747, 1646387773, 539615019, -47589847, 539610409, -483791061, -282337495, 657054505, 623501353, -14579830, 730285629, -1431655716, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 984)
      e:setClock(480)
      goto J1332
      ::J368::
      e:JUMP_IF_NEQ({r = 10016}, 1, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J696
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6881283, 1646387773, 539615019, -47589847, 539610409, -483791061, -282337495, 657054505, 623501353, -113473654, 730285629, -1431655716, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 656)
      e:setClock(480)
      goto J1332
      ::J696::
      e:JUMP_IF_NEQ({r = 10016}, 2, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J1024
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(6946819, 1646387773, 539615019, -47589847, 539610409, -483791061, -282337495, 657054505, 623501353, 472287114, 730285629, -1431655716, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 328)
      e:setClock(480)
      goto J1332
      ::J1024::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 308)
      if e:took_jump() then
        e:setClock(480)
        goto J1332
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(3900)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7012355, 1646387773, 539615019, -47589847, 539610409, -483791061, -282337495, 657054505, 623501353, -180713590, 730285629, -1431655716, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1332::
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_ANM(147)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1124073472)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:SET_BULLET_SOUND(7, 25)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:SET_INT({w = 10015}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10002}, 0)
      e:INIT_BULLET_CMD(0, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:at(540)
      e:OP0()
      ::J1652::
      e:PLAY_SOUND(5)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_INT({w = 10037}, 14)
      e:SET_INT({w = 10038}, 4)
      e:SET_FLOAT({w = 1176298496}, 0.02617993950843811)
      e:SUB_CALL(56)
      e:at(541)
      e:SET_INT({w = 10037}, 14)
      e:SET_INT({w = 10038}, 4)
      e:SET_FLOAT({w = 1176298496}, -0.02617993950843811)
      e:SUB_CALL(56)
      e:SUB_FLOAT({w = 1176260608}, 80.0, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, 128.0, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:at(549)
      e:op(0x0e, 'SET_INT', {w = 10037}, 10)
      e:op(0x0e, 'SET_INT', {w = 10038}, 6)
      e:op(0x0e, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x0e, 'SUB_CALL', 56)
      e:SUB_FLOAT({w = 1176260608}, 304.0, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, 128.0, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:at(550)
      e:op(0x0e, 'SET_INT', {w = 10037}, 10)
      e:op(0x0e, 'SET_INT', {w = 10038}, 6)
      e:op(0x0e, 'SET_FLOAT', {w = 1176298496}, -0.02617993950843811)
      e:op(0x0e, 'SUB_CALL', 56)
      e:SUB_FLOAT({w = 1176260608}, 136.0, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, 144.0, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:at(551)
      e:op(0x04, 'SET_INT', {w = 10037}, 6)
      e:op(0x04, 'SET_INT', {w = 10038}, 5)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, -0.02617993950843811)
      e:op(0x04, 'SUB_CALL', 56)
      e:op(0x08, 'SET_INT', {w = 10037}, 10)
      e:op(0x08, 'SET_INT', {w = 10038}, 5)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, -0.02617993950843811)
      e:op(0x08, 'SUB_CALL', 56)
      e:SUB_FLOAT({w = 1176260608}, 248.0, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, 144.0, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:at(552)
      e:op(0x04, 'SET_INT', {w = 10037}, 6)
      e:op(0x04, 'SET_INT', {w = 10038}, 5)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x04, 'SUB_CALL', 56)
      e:op(0x08, 'SET_INT', {w = 10037}, 10)
      e:op(0x08, 'SET_INT', {w = 10038}, 5)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x08, 'SUB_CALL', 56)
      e:at(612)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:at(672)
      e:SET_INT({w = 10037}, 10)
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, 0.02617993950843811)
      e:SUB_CALL(57)
      e:PLAY_SOUND(5)
      e:at(682)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(742)
      e:SET_INT({w = 10037}, 12)
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, -0.02617993950843811)
      e:SUB_CALL(57)
      e:PLAY_SOUND(5)
      e:at(747)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(807)
      e:op(0x01, 'SET_INT', {w = 10037}, 10)
      e:op(0x01, 'SET_INT', {w = 10038}, 3)
      e:op(0x01, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x01, 'SUB_CALL', 57)
      e:op(0x02, 'SET_INT', {w = 10037}, 14)
      e:op(0x02, 'SET_INT', {w = 10038}, 2)
      e:op(0x02, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x02, 'SUB_CALL', 57)
      e:op(0x04, 'SET_INT', {w = 10037}, 16)
      e:op(0x04, 'SET_INT', {w = 10038}, 3)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x04, 'SUB_CALL', 57)
      e:op(0x08, 'SET_INT', {w = 10037}, 18)
      e:op(0x08, 'SET_INT', {w = 10038}, 2)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 0.02617993950843811)
      e:op(0x08, 'SUB_CALL', 57)
      e:PLAY_SOUND(5)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(867)
      e:SET_INT({w = 10037}, 16)
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, -0.02617993950843811)
      e:SUB_CALL(57)
      e:PLAY_SOUND(5)
      e:MOVE_POS_TIME(80, 4, 1128267776, 1121976320, 0)
      e:INC({w = 10015})
      e:at(947)
      e:JUMP(540, -1812)
      e:setClock(540)
      goto J1652
      e:END()
  end,

  [56] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1008981770, {r = 1176290304})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(3, 0, 0, -1, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 8)
      e:op(0x01, 'SET_FLOAT', {w = 1176260608}, 0.03500000014901161)
      e:op(0x02, 'SET_FLOAT', {w = 1176260608}, 0.041999999433755875)
      e:op(0x04, 'SET_FLOAT', {w = 1176260608}, 0.04500000178813934)
      e:op(0x08, 'SET_FLOAT', {w = 1176260608}, 0.04699999839067459)
      ::J220::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:SPAWN_BULLET_PATTERN_RING_ABS(657326088, {r = 10029}, {r = 1}, 1056964608, 1065353216, 0, 1061752795, 8752)
      e:op(0x01, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.007000000216066837)
      e:op(0x02, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.00800000037997961)
      e:op(0x04, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.008428571745753288)
      e:op(0x08, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.008714285679161549)
      e:DEC_JUMP(0, -180, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J220
      end
      e:SUB_RET()
      e:END()
  end,

  [57] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1012202996, {r = 1176290304})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(2, 128, 0, 1, 1, 0, -998653952)
      e:SET_INT({w = 10012}, 8)
      e:op(0x01, 'SET_FLOAT', {w = 1176260608}, 0.03500000014901161)
      e:op(0x02, 'SET_FLOAT', {w = 1176260608}, 0.04500000178813934)
      e:op(0x04, 'SET_FLOAT', {w = 1176260608}, 0.04699999839067459)
      e:op(0x08, 'SET_FLOAT', {w = 1176260608}, 0.04899999871850014)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176281088}, 3.1415927410125732)
      ::J244::
      e:INIT_BULLET_CMD(3, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:op(0x01, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326088, {r = 10029}, {r = 1}, 1056964608, 1065353216, 1176261632, {r = 1050728828}, 8880)
      e:op(0x02, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326088, {r = 10029}, {r = 1}, 1056964608, 1065353216, 1176261632, {r = 1048971922}, 8880)
      e:op(0x04, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326088, {r = 10029}, {r = 1}, 1056964608, 1065353216, 1176261632, {r = 1048016377}, 8880)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_SPREAD_ABS', 657326088, {r = 10029}, {r = 1}, 1056964608, 1065353216, 1176261632, {r = 1046857978}, 8880)
      e:op(0x01, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.007428571581840515)
      e:op(0x02, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.008857143111526966)
      e:op(0x04, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.009142857044935226)
      e:op(0x08, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.009428570978343487)
      e:DEC_JUMP(0, -312, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J244
      end
      e:SUB_RET()
      e:END()
  end,

  [58] = function(e)
      e:at(0)
      e:END_SPELLCARD()
      e:SPAWN_ITEMS(10)
      e:SPAWN_POINT_ITEMS(10)
      e:SET_INVINCIBILITY_TIMER(120)
      e:SET_LIFE(6000)
      e:SET_NUM_BOSS_LIFE_MARKERS(0)
      e:SET_BOSS_HEALTH(0, 0, 6000, 16752800)
      e:SET_DEATH_TYPE(2)
      e:SET_DEATH_CALLBACK_SUB(62)
      e:at(120)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 96.0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 240, 328)
      if e:took_jump() then
        e:setClock(240)
        goto J520
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(5940)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7077891, 775904551, 69263147, 1646852411, -1002683608, 1713921850, -2020975321, 1495416639, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(240)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(120)
      e:JUMP(600, 984)
      e:setClock(600)
      goto J1484
      ::J520::
      e:JUMP_IF_NEQ({r = 10016}, 1, 360, 328)
      if e:took_jump() then
        e:setClock(360)
        goto J848
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(5940)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7143427, 775904551, 69263147, 1646852411, -1002683608, 1713921850, -2020975321, 1310980412, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(360)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(120)
      e:JUMP(600, 656)
      e:setClock(600)
      goto J1484
      ::J848::
      e:JUMP_IF_NEQ({r = 10016}, 2, 480, 328)
      if e:took_jump() then
        e:setClock(480)
        goto J1176
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(5940)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7208963, 775904551, 69263147, 1646852411, -1002683608, 1713921850, -2020975321, 440196645, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(480)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(120)
      e:JUMP(600, 328)
      e:setClock(600)
      goto J1484
      ::J1176::
      e:JUMP_IF_NEQ({r = 10016}, 3, 600, 308)
      if e:took_jump() then
        e:setClock(600)
        goto J1484
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(5940)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7274499, 775904551, 69263147, 1646852411, -1002683608, 1713921850, -2020975321, 2116280352, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(600)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(120)
      ::J1484::
      e:SET_INVINCIBILITY_TIMER(360)
      e:SET_ANM(147)
      e:SET_MOVEMENT_BOUNDS(1115684864, 1111490560, 1134559232, 1119879168)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:SET_BULLET_SOUND(7, 25)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1119879168, 0)
      e:SET_INT({w = 10015}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10002}, 0)
      e:INIT_BULLET_CMD(0, 8192, 1, 300, -1, -1082130432, -1082130432)
      e:at(660)
      e:OP0()
      e:op(0x01, 'SET_INT', {w = 10037}, 24)
      e:op(0x01, 'SET_INT', {w = 10038}, 1)
      e:op(0x01, 'SET_FLOAT', {w = 1176298496}, 0.0)
      e:op(0x01, 'SUB_CALL', 60)
      e:op(0x02, 'SET_INT', {w = 10037}, 32)
      e:op(0x02, 'SET_INT', {w = 10038}, 1)
      e:op(0x02, 'SET_FLOAT', {w = 1176298496}, 0.0)
      e:op(0x02, 'SUB_CALL', 60)
      e:op(0x04, 'SET_INT', {w = 10037}, 38)
      e:op(0x04, 'SET_INT', {w = 10038}, 1)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 0.0)
      e:op(0x04, 'SUB_CALL', 60)
      e:op(0x08, 'SET_INT', {w = 10037}, 42)
      e:op(0x08, 'SET_INT', {w = 10038}, 1)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 0.0)
      e:op(0x08, 'SUB_CALL', 60)
      e:at(720)
      e:SET_SUB_ANM(0, 153)
      e:SET_ANM(147)
      e:SET_GRAZE_SIZE(1135738880, 1107296256, 1107296256)
      e:SET_INT({w = 10001}, 0)
      e:SET_INT({w = 10003}, 10)
      e:at(820)
      e:OP0()
      e:SET_INT({w = 10015}, 0)
      ::J2240::
      e:SET_FLOAT({w = 1176260608}, 1.3962633609771729)
      e:SET_INT({w = 10037}, 2)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, 0.02617993950843811)
      e:SUB_CALL(59)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 2.094395160675049)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, 2)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, 0.02617993950843811)
      e:SUB_CALL(59)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 2.094395160675049)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, 2)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, 0.02617993950843811)
      e:SUB_CALL(59)
      e:at(880)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 4, {r = 1176260608}, 1.5)
      e:at(1020)
      e:SET_FLOAT({w = 1176260608}, -1.3962633609771729)
      e:SET_INT({w = 10037}, 4)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, -0.02617993950843811)
      e:SUB_CALL(59)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 2.094395160675049)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, 4)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, -0.02617993950843811)
      e:SUB_CALL(59)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 2.094395160675049)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, 4)
      e:SET_FLOAT({w = 1176298496}, 1.5707963705062866)
      e:SET_FLOAT({w = 1176299520}, {r = 1176260608})
      e:SET_FLOAT({w = 1176300544}, -0.02617993950843811)
      e:SUB_CALL(59)
      e:JUMP_IF_LT({r = 10016}, 2, 1020, 156)
      if e:took_jump() then
        e:setClock(1020)
        goto J3224
      end
      e:MOD({w = 10002}, {r = 10015}, 2)
      e:JUMP_IF_NEQ({r = 10002}, 1, 1020, 104)
      if e:took_jump() then
        e:setClock(1020)
        goto J3224
      end
      e:SET_INT({w = 10037}, 20)
      e:SET_INT({w = 10038}, 1)
      e:SET_FLOAT({w = 1176298496}, 0.0)
      e:SUB_CALL(60)
      ::J3224::
      e:JUMP_IF_LT({r = 10003}, 5, 1020, 72)
      if e:took_jump() then
        e:setClock(1020)
        goto J3296
      end
      e:SUB({w = 10003}, {r = 10003}, 1)
      e:SET_PERIODIC_CALLBACK({w = 10003}, 61)
      ::J3296::
      e:INC({w = 10015})
      e:at(1140)
      e:JUMP(820, -1072)
      e:setClock(820)
      goto J2240
      e:END()
  end,

  [59] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(1, 8192, 1, 400, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(2, 32, 0, 120, -1, 1002740646, {r = 1176292352})
      e:op(0x07, 'SET_INT', {w = 10012}, 3)
      e:op(0x08, 'SET_INT', {w = 10012}, 4)
      e:op(0x07, 'SET_FLOAT', {w = 1176260608}, 0.01600000075995922)
      e:op(0x08, 'SET_FLOAT', {w = 1176260608}, 0.029999999329447746)
      e:PLAY_SOUND(7)
      e:MUL_FLOAT({w = 1176262656}, {r = 1176292352}, 1090519040)
      ::J200::
      e:INIT_BULLET_CMD(3, 16, 0, 60, -1, {r = 1176260608}, -998653952)
      e:SET_FLOAT({w = 1176261632}, {r = 1176291328})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 8.0, 0.5, 0.0, 10033.0, {r = 8304})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176262656})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 6.5, 0.5, 0.0, 10033.0, {r = 8304})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176262656})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 5.0, 0.5, 0.0, 10033.0, {r = 8304})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176262656})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 3.5, 0.5, 0.0, 10033.0, {r = 8304})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176262656})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 2.0, 0.5, 0.0, 10033.0, {r = 8304})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176262656})
      e:NORMALIZE_ANGLE({w = 1176261632})
      e:INIT_BULLET_CMD(0, 64, 0, 80, 1, {r = 1176261632}, 1045220557)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(657260552, {r = 2}, 1, 0.5, 0.5, 0.0, 10033.0, {r = 8304})
      e:op(0x07, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.00800000037997961)
      e:op(0x08, 'SUB_FLOAT', {w = 1176260608}, {r = 1176260608}, 0.009999999776482582)
      e:DEC_JUMP(0, -812, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J200
      end
      e:SUB_RET()
      e:END()
  end,

  [60] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 80, -1, 1017370378, {r = 1176290304})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 5)
      e:SET_FLOAT({w = 1176260608}, 0.03999999910593033)
      e:PLAY_SOUND(7)
      ::J136::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:SPAWN_BULLET_PATTERN_RING_ABS(657326090, {r = 10029}, {r = 1}, 1056964608, 1065353216, 0, 1061752795, 8240)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.012000000104308128)
      e:DEC_JUMP(0, -108, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J136
      end
      e:SUB_RET()
      e:END()
  end,

  [61] = function(e)
      e:at(0)
      e:RAND_ADD({w = 10000}, 4, 1)
      e:INIT_BULLET_CMD(0, 0, 0, -1, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(1, 0, 0, -1, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(2, 0, 0, -1, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(3, 0, 0, -1, -1, -1082130432, -1082130432)
      e:INIT_BULLET_CMD(4, 0, 0, -1, -1, -1082130432, -1082130432)
      e:JUMP_IF_LT({r = 10015}, 6, 0, 92)
      if e:took_jump() then
        e:setClock(0)
        goto J316
      end
      e:RAND_FLOAT({w = 1176266752}, 1017370378)
      e:RAND_FLOAT_ADD({w = 1176267776}, 1003348782, -1152523474)
      e:JUMP(0, 152)
      e:setClock(0)
      goto J448
      ::J316::
      e:JUMP_IF_LT({r = 10015}, 3, 0, 92)
      if e:took_jump() then
        e:setClock(0)
        goto J408
      end
      e:SET_FLOAT({w = 1176266752}, 0.0)
      e:RAND_FLOAT_ADD({w = 1176267776}, 1001099942, -1154772314)
      e:JUMP(0, 60)
      e:setClock(0)
      goto J448
      ::J408::
      e:SET_FLOAT({w = 1176266752}, 0.0)
      e:SET_FLOAT({w = 1176267776}, 0.0)
      ::J448::
      e:INIT_BULLET_CMD(0, 32, 0, 50, -1, {r = 1176266752}, {r = 1176267776})
      e:RAND_FLOAT({w = 1176260608}, 1136656384)
      e:RAND_FLOAT_ADD({w = 1176261632}, 1126170624, 1115684864)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176274944})
      e:SUB_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176275968})
      e:SET_SHOOT_OFFSET({w = 1176260608}, {r = 1176261632}, 0)
      e:RAND_FLOAT_ADD({w = 1176260608}, 1060320051, 1053609165)
      e:SPAWN_BULLET_PATTERN_RING_ABS(262146, 2, 1, 1176260608, {r = 1065353216}, 1070141403, 0, 36)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SUB_RET()
      e:END()
  end,

  [62] = function(e)
      e:at(0)
      e:SET_INT({w = 10027}, 1)
      e:SET_SCRIPT_WAIT_TIME(5)
      e:SUB_CALL(72)
      e:SET_SUB_ANM(0, -1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:RUN_EX_INS(19, 0)
      e:SET_INVINCIBILITY_TIMER(240)
      e:SET_ANM(154)
      e:SET_MOVE_ANM(-1, -1, 65535)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_DEATH_TYPE(3)
      e:SET_DEATH_CALLBACK_SUB(73)
      e:at(120)
      e:SPAWN_ENEMY_ABS(63, 0, 0, 0, 1, -2, 10)
      e:at(480)
      e:SET_FLOAT({w = 1176290304}, 192.0)
      e:SET_FLOAT({w = 1176291328}, 96.0)
      e:RUN_EX_INS(20, 0)
      e:JUMP_IF_NEQ({r = 10016}, 0, 480, 312)
      if e:took_jump() then
        e:setClock(480)
        goto J640
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(4020)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7405567, 389996331, 456661543, 1076004746, 1294401599, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 936)
      e:setClock(480)
      goto J1556
      ::J640::
      e:JUMP_IF_NEQ({r = 10016}, 1, 480, 312)
      if e:took_jump() then
        e:setClock(480)
        goto J952
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(4020)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7471103, 389996331, 456661543, -81492086, 1294401599, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 624)
      e:setClock(480)
      goto J1556
      ::J952::
      e:JUMP_IF_NEQ({r = 10016}, 2, 480, 312)
      if e:took_jump() then
        e:setClock(480)
        goto J1264
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(4020)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7536639, 389996331, 456661543, 1948682122, 1294401599, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:SET_INVINCIBILITY_TIMER(240)
      e:JUMP(480, 312)
      e:setClock(480)
      goto J1556
      ::J1264::
      e:JUMP_IF_NEQ({r = 10016}, 3, 480, 292)
      if e:took_jump() then
        e:setClock(480)
        goto J1556
      end
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(4020)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT({w = 10015}, 0)
      e:MOVE_POS_TIME(120, 4, {r = 1176290304}, {r = 1176291328}, 0)
      e:BEGIN_SPELLCARD(7602175, 389996331, 456661543, 4097930, 1294401599, -1428411513, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:SET_INVINCIBILITY_TIMER(240)
      ::J1556::
      e:SET_IS_SURVIVAL_SPELLCARD(1)
      e:SET_INVINCIBILITY_TIMER(360)
      e:at(600)
      e:SET_BULLET_RANK_PARAMS(0, 0, 0, 0, 0, 0)
      e:SET_FLOAT({w = 1176260608}, -0.09817477315664291)
      e:SET_FLOAT({w = 1176261632}, 0.6000000238418579)
      e:SET_INT({w = 10000}, 0)
      e:SET_BULLET_SOUND(7, 25)
      e:MOVE_POS_TIME(60, 4, 1128267776, 1121976320, 0)
      e:at(660)
      e:SET_MOVEMENT_BOUNDS(1124073472, 1119879168, 1132462080, 1124073472)
      e:SET_HAS_NO_COLLISION(0)
      e:SET_ANM(154)
      e:SET_INT({w = 10015}, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_INT({w = 10002}, 0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      e:SET_FLOAT({w = 1176262656}, 0.5)
      e:op(0x01, 'SET_INT', {w = 10002}, 20)
      e:op(0x02, 'SET_INT', {w = 10002}, 28)
      e:op(0x04, 'SET_INT', {w = 10002}, 28)
      e:op(0x08, 'SET_INT', {w = 10002}, 28)
      e:SET_INT({w = 10003}, 6)
      ::J1996::
      e:SET_FLOAT({w = 1176260608}, {r = 1176317952})
      e:DIV({w = 10029}, {r = 10003}, 2)
      e:SPAWN_ENEMY_REL(67, 0, 0, 0, 10, -2, 10)
      e:SPAWN_ENEMY_REL(68, 0, 0, 0, 10, -2, 10)
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(64)
      e:DIV_FLOAT({w = 1176264704}, 1078530011, {r = 1176258560})
      e:at(670)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176264704})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 2)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(65)
      e:at(680)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176264704})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(64)
      e:at(690)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176264704})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 2)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(65)
      e:at(700)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176264704})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 3)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(64)
      e:at(710)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176264704})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SET_INT({w = 10037}, {r = 10002})
      e:SET_INT({w = 10038}, 2)
      e:SET_FLOAT({w = 1176298496}, {r = 1176260608})
      e:SET_FLOAT({w = 1176299520}, {r = 1176261632})
      e:SET_FLOAT({w = 1176300544}, {r = 1176262656})
      e:SUB_CALL(65)
      e:at(830)
      e:SET_FLOAT({w = 1176266752}, 3.1415927410125732)
      e:SET_FLOAT({w = 1176267776}, 0.06283185631036758)
      e:SET_INT({w = 10000}, 8)
      e:SPAWN_ENEMY_REL(70, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10037}, 32)
      e:SET_INT({w = 10038}, 1)
      e:SET_FLOAT({w = 1176298496}, {r = 1176317952})
      e:SET_FLOAT({w = 1176299520}, 0.005235987715423107)
      e:SET_FLOAT({w = 1176300544}, 0.800000011920929)
      e:SUB_CALL(66)
      e:at(860)
      e:SET_FLOAT({w = 1176266752}, 0.0)
      e:SET_FLOAT({w = 1176267776}, -0.06283185631036758)
      e:SET_INT({w = 10000}, 8)
      e:SPAWN_ENEMY_REL(70, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10037}, 32)
      e:SET_INT({w = 10038}, 1)
      e:SET_FLOAT({w = 1176298496}, {r = 1176317952})
      e:SET_FLOAT({w = 1176299520}, -0.005235987715423107)
      e:SET_FLOAT({w = 1176300544}, 0.800000011920929)
      e:SUB_CALL(66)
      e:at(890)
      e:SET_FLOAT({w = 1176266752}, 3.1415927410125732)
      e:SET_FLOAT({w = 1176267776}, 0.06283185631036758)
      e:SET_INT({w = 10000}, 0)
      e:SPAWN_ENEMY_REL(71, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10037}, 38)
      e:SET_INT({w = 10038}, 1)
      e:SET_FLOAT({w = 1176298496}, {r = 1176317952})
      e:SET_FLOAT({w = 1176299520}, 0.010471975430846214)
      e:SET_FLOAT({w = 1176300544}, 0.800000011920929)
      e:SUB_CALL(66)
      e:at(920)
      e:SET_FLOAT({w = 1176266752}, 3.1415927410125732)
      e:SET_FLOAT({w = 1176267776}, 0.06283185631036758)
      e:SET_INT({w = 10000}, 1)
      e:SPAWN_ENEMY_REL(71, 0, 0, 0, 1, -2, 10)
      e:SET_INT({w = 10037}, 40)
      e:SET_INT({w = 10038}, 1)
      e:SET_FLOAT({w = 1176298496}, {r = 1176317952})
      e:SET_FLOAT({w = 1176299520}, -0.010471975430846214)
      e:SET_FLOAT({w = 1176300544}, 0.800000011920929)
      e:SUB_CALL(66)
      e:GET_EXIT_ANGLE({w = 1176260608}, -1068953637, 1078530011)
      e:MOVE_DIR_TIME(60, 0, {r = 1176260608}, 0.20000000298023224)
      e:at(980)
      e:op(0x04, 'SET_INT', {w = 10037}, 24)
      e:op(0x04, 'SET_INT', {w = 10038}, 0)
      e:op(0x04, 'SET_FLOAT', {w = 1176298496}, 1.5707963705062866)
      e:op(0x04, 'SET_FLOAT', {w = 1176299520}, 0.0)
      e:op(0x04, 'SET_FLOAT', {w = 1176300544}, {r = 1176262656})
      e:op(0x04, 'SUB_CALL', 69)
      e:op(0x08, 'SET_INT', {w = 10037}, 24)
      e:op(0x08, 'SET_INT', {w = 10038}, 0)
      e:op(0x08, 'SET_FLOAT', {w = 1176298496}, 1.5707963705062866)
      e:op(0x08, 'SET_FLOAT', {w = 1176299520}, 0.0)
      e:op(0x08, 'SET_FLOAT', {w = 1176300544}, {r = 1176262656})
      e:op(0x08, 'SUB_CALL', 69)
      e:ADD_FLOAT({w = 1176262656}, {r = 1176262656}, 0.07999999821186066)
      e:ADD({w = 10002}, {r = 10002}, 3)
      e:ADD({w = 10003}, {r = 10003}, 2)
      e:at(1075)
      e:JUMP(660, -2264)
      e:setClock(660)
      goto J1996
      e:END()
  end,

  [63] = function(e)
      e:at(0)
      e:SET_ANM(155)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:at(600)
      e:UNIMP()
      e:END()
  end,

  [64] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1008981770, {r = 1176291328})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 3)
      e:SET_FLOAT({w = 1176260608}, 0.05999999865889549)
      ::J120::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:SPAWN_BULLET_PATTERN_RING_ABS(657326088, {r = 10029}, {r = 1}, 1176292352, {r = 1065353216}, 1176290304, {r = 1061752795}, 8752)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.032499998807907104)
      e:DEC_JUMP(0, -108, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J120
      end
      e:SUB_RET()
      e:END()
  end,

  [65] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1008981770, {r = 1176291328})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 2)
      e:SET_FLOAT({w = 1176260608}, 0.05999999865889549)
      ::J120::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:SPAWN_BULLET_PATTERN_RING_ABS(657326088, {r = 10029}, {r = 1}, 1176292352, {r = 1065353216}, 1176290304, {r = 1061752795}, 8752)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.06499999761581421)
      e:DEC_JUMP(0, -108, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J120
      end
      e:SUB_RET()
      e:END()
  end,

  [66] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1008981770, {r = 1176291328})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 3)
      e:SET_FLOAT({w = 1176260608}, 0.05999999865889549)
      e:op(0x04, 'ADD', {w = 10029}, {r = 10029}, 3)
      e:op(0x08, 'SUB', {w = 10029}, {r = 10029}, 5)
      ::J168::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:op(0x07, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326088, {r = 10029}, {r = 1}, 1176292352, {r = 1065353216}, 1176290304, {r = 1061752795}, 8752)
      e:op(0x08, 'SPAWN_BULLET_PATTERN_RING_ABS', 657326088, {r = 10029}, {r = 2}, 1176292352, {r = 1050253722}, 1176290304, {r = 0}, 8752)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.032499998807907104)
      e:DEC_JUMP(0, -152, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J168
      end
      e:SUB_RET()
      e:END()
  end,

  [67] = function(e)
      e:at(0)
      e:SET_ANM(155)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_INT({w = 10012}, {r = 10029})
      e:DIV_FLOAT({w = 1176261632}, 1078530011, {r = 1176286208})
      e:DIV_FLOAT({w = 1176262656}, {r = 1176261632}, 1073741824)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176262656}, 1.5707963705062866)
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176261632})
      e:PLAY_SOUND(13)
      e:SET_INT({w = 10001}, 0)
      ::J272::
      e:SET_LASER_IDX({w = 10001})
      e:INC({w = 10001})
      e:ADD_FLOAT({w = 1176262656}, {r = 1176260608}, 1.0471975803375244)
      e:NORMALIZE_ANGLE({w = 1176262656})
      e:SPAWN_LASER_PATTERN_FIXED(262145, 1176262656, {r = 0}, 1115684864, 1138753536, 1138753536, 1098907648, 120, 120, 60, 90, 30, 0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:DEC_JUMP(0, -176, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J272
      end
      e:SET_INT({w = 10013}, 60)
      e:INIT_INTERP({w = 1176260608}, 60, 0, 4, 0, -1081734510, 0, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      ::J576::
      e:SET_INT({w = 10012}, {r = 10029})
      e:SET_INT({w = 10001}, 0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176260608}, {r = 1176261632})
      e:SET_FLOAT({w = 1176261632}, {r = 1176260608})
      ::J660::
      e:ADD_LASER_ANGLE({w = 10001}, {r = 1176262656})
      e:INC({w = 10001})
      e:DEC_JUMP(0, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J660
      end
      e:at(1)
      e:DEC_JUMP(0, -144, {r = 10013})
      if e:took_jump() then
        e:setClock(0)
        goto J576
      end
      e:UNIMP()
      e:END()
  end,

  [68] = function(e)
      e:at(0)
      e:SET_ANM(155)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_INT({w = 10012}, {r = 10029})
      e:DIV_FLOAT({w = 1176261632}, 1078530011, {r = 1176286208})
      e:DIV_FLOAT({w = 1176262656}, {r = 1176261632}, 1073741824)
      e:SUB_FLOAT({w = 1176260608}, 1.5707963705062866, {r = 1176262656})
      e:ADD_FLOAT({w = 1176261632}, {r = 1176261632}, {r = 1176261632})
      e:PLAY_SOUND(16)
      e:SET_INT({w = 10001}, 0)
      ::J272::
      e:SET_LASER_IDX({w = 10001})
      e:INC({w = 10001})
      e:SUB_FLOAT({w = 1176262656}, {r = 1176260608}, 1.0471975803375244)
      e:NORMALIZE_ANGLE({w = 1176262656})
      e:SPAWN_LASER_PATTERN_FIXED(524289, 1176262656, {r = 0}, 1115684864, 1138753536, 1138753536, 1098907648, 120, 120, 60, 90, 30, 0)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, {r = 1176261632})
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:DEC_JUMP(0, -176, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J272
      end
      e:SET_INT({w = 10013}, 60)
      e:INIT_INTERP({w = 1176260608}, 60, 0, 4, 0, 1065749138, 0, 0)
      e:SET_FLOAT({w = 1176260608}, 0.0)
      e:SET_FLOAT({w = 1176261632}, 0.0)
      ::J576::
      e:SET_INT({w = 10012}, {r = 10029})
      e:SET_INT({w = 10001}, 0)
      e:SUB_FLOAT({w = 1176262656}, {r = 1176260608}, {r = 1176261632})
      e:SET_FLOAT({w = 1176261632}, {r = 1176260608})
      ::J660::
      e:ADD_LASER_ANGLE({w = 10001}, {r = 1176262656})
      e:INC({w = 10001})
      e:DEC_JUMP(0, -36, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J660
      end
      e:at(1)
      e:DEC_JUMP(0, -144, {r = 10013})
      if e:took_jump() then
        e:setClock(0)
        goto J576
      end
      e:UNIMP()
      e:END()
  end,

  [69] = function(e)
      e:at(0)
      e:INIT_BULLET_CMD(0, 32, 0, 120, -1, 1008981770, {r = 1176291328})
      e:INIT_BULLET_CMD(1, 8192, 1, 200, -1, -1082130432, -1082130432)
      e:SET_INT({w = 10012}, 3)
      e:SET_FLOAT({w = 1176260608}, 0.05999999865889549)
      ::J120::
      e:INIT_BULLET_CMD(2, 16, 0, 80, -1, {r = 1176260608}, -998653952)
      e:SPAWN_BULLET_PATTERN_RING_SHIFTED_ABS(657326090, {r = 10029}, {r = 1}, 1176292352, {r = 1065353216}, 1176290304, {r = 1061752795}, 8752)
      e:SUB_FLOAT({w = 1176260608}, {r = 1176260608}, 0.032499998807907104)
      e:DEC_JUMP(0, -108, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J120
      end
      e:SUB_RET()
      e:END()
  end,

  [70] = function(e)
      e:at(0)
      e:SET_ANM(12)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:PLAY_SOUND(5)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_HAS_NO_COLLISION(1)
      e:MOVE_ORBIT(120, {r = 1176274944}, {r = 1176275968}, {r = 1176276992}, {r = 1176266752}, {r = 1176267776}, 0, 1065353216)
      e:at(30)
      e:SET_INT({w = 10012}, 30)
      ::J200::
      e:SPAWN_ITEM({w = 10000})
      e:at(35)
      e:DEC_JUMP(30, -16, {r = 10012})
      if e:took_jump() then
        e:setClock(30)
        goto J200
      end
      e:UNIMP()
      e:END()
  end,

  [71] = function(e)
      e:at(0)
      e:SET_ANM(12)
      e:SET_HITBOX_SIZE(8.0, 8.0, 32.0)
      e:SET_DEATH_ANM(1023)
      e:PLAY_SOUND(5)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_IS_HITTABLE(0)
      e:SET_HAS_CONTACT_HITBOX(0)
      e:SET_HAS_NO_COLLISION(1)
      e:MOVE_ORBIT(120, {r = 1176274944}, {r = 1176275968}, {r = 1176276992}, {r = 1176266752}, {r = 1176267776}, 0, 1065353216)
      e:at(30)
      e:SET_INT({w = 10012}, 10)
      ::J200::
      e:SPAWN_ITEM({w = 10000})
      e:at(40)
      e:DEC_JUMP(30, -16, {r = 10012})
      if e:took_jump() then
        e:setClock(30)
        goto J200
      end
      e:UNIMP()
      e:END()
  end,

  [72] = function(e)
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
      e:SPAWN_MOVING_PARTICLES(32, 1, -1, {r = 1176260608}, 0, 0)
      e:at(2)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -1, {r = 1176260608}, 0, 0)
      e:at(3)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(4)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(6)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(7)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(8)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(9)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -128, {r = 1176260608}, 0, 0)
      e:at(10)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -128, {r = 1176260608}, 0, 0)
      e:PLAY_SOUND(7)
      e:DEC_JUMP(0, -776, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J212
      end
      e:PLAY_SOUND(18)
      e:SPAWN_MOVING_PARTICLES(32, 64, -8355585, -998653952, 0, 0)
      e:END_SPELLCARD()
      e:SUB_RET()
      e:END()
  end,

  [73] = function(e)
      e:at(0)
      e:RUN_EX_INS(10, 2)
      e:SET_DEATH_TYPE(0)
      e:SET_DEATH_CALLBACK_SUB(73)
      e:SET_INT({w = 10012}, 6)
      e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1.0, 1.0, 1.0)
      ::J100::
      e:at(1)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -1, {r = 1176260608}, 0, 0)
      e:at(2)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -1, {r = 1176260608}, 0, 0)
      e:at(3)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(4)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -32640, {r = 1176260608}, 0, 0)
      e:at(5)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(6)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8323200, {r = 1176260608}, 0, 0)
      e:at(7)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(8)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -8355585, {r = 1176260608}, 0, 0)
      e:at(9)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -128, {r = 1176260608}, 0, 0)
      e:at(10)
      e:ADD_FLOAT({w = 1176260608}, {r = 1176260608}, 0.19634954631328583)
      e:NORMALIZE_ANGLE({w = 1176260608})
      e:SPAWN_MOVING_PARTICLES(32, 1, -128, {r = 1176260608}, 0, 0)
      e:PLAY_SOUND(7)
      e:DEC_JUMP(0, -776, {r = 10012})
      if e:took_jump() then
        e:setClock(0)
        goto J100
      end
      e:RUN_EX_INS(11, 0)
      e:RUN_EX_INS(10, 4)
      e:PLAY_SOUND(18)
      e:SPAWN_MOVING_PARTICLES(32, 64, -8355585, -998653952, 0, 0)
      e:END_SPELLCARD()
      e:at(70)
      e:RUN_EX_INS(11, 1)
      e:SET_BOSS(-1)
      e:SET_LIFE(0)
      e:at(4070)
      e:UNIMP()
      e:END()
  end,

}

return stage
