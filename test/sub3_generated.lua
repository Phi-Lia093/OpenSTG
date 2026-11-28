-- ecldata1.ecl sub 3: 12 instructions
-- from test/ecl_to_lua_flow.py; jumps are expressed as Lua loops

return {
  [3] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(24.0, 24.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ANM(0)
      e:SET_MOVE_ANM(196608, 65540, 2)
      e:MOVE_DIR_TIME(60, 4, 1.5707963705062866, 2.799999952316284)
      e:at(60)
      e:RAND_FLOAT_ADD(1176260608, 1040583314, 1051168054)
      e:RAND_FLOAT_ADD(1176261632, 1061997773, 1071225242)
      e:MOVE_DIR_TIME(0, 0, 1176260608, 1176261632)
      e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(393216, 2, 1, 2.0, 1.0, 0.0, 0.09817477315664291, 516)
      e:at(2060)
      e:UNIMP()
      e:at(4294967295)
      e:END()
  end,
}
