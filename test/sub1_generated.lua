-- ecldata1.ecl sub 1: 49 instructions
-- from test/ecl_to_lua_flow.py; jumps are expressed as Lua loops

return {
  [1] = function(e)
      e:at(0)
      e:SET_ANM(0)
      e:SET_HITBOX_SIZE(0.0, 0.0, 32.0)
      e:SET_DEATH_ANM(768)
      e:SET_ENEMY_CAN_DIE(0)
      e:SET_DESPAWN_ON_OOB(1)
      e:SET_HAS_NO_COLLISION(1)
      e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1.0, 1.0, 1.0)
      e:SPAWN_PARTICLES(20, 64, -1)
      e:SET_INT(10012, 133)
      -- loop +176..+200: jumps back with clock 0
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_PARTICLES(20, 4, -1)
        e:jumped(3, 0)
      end
      e:at(3)
      e:SET_INT(10012, 700)
      -- loop +244..+268: jumps back with clock 3
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_PARTICLES(20, 2, -1)
        e:jumped(6, 3)
      end
      e:at(6)
      e:SET_INT(10012, 60)
      e:SET_FLOAT(1176260608, 1.0)
      e:SET_FLOAT(1176261632, 1.0)
      e:SET_FLOAT(1176262656, 1.0)
      -- loop +372..+696: jumps back with clock 6
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_PARTICLES(20, 1, -1)
        e:SUB_FLOAT(1176260608, 1176260608, 0.0016666667070239782)
        e:SUB_FLOAT(1176261632, 1176261632, 0.0011111111380159855)
        e:SUB_FLOAT(1176262656, 1176262656, 0.0005555555690079927)
        e:at(7)
        e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1176261632, 1176262656, 1176260608)
        e:SUB_FLOAT(1176260608, 1176260608, 0.0016666667070239782)
        e:SUB_FLOAT(1176261632, 1176261632, 0.0011111111380159855)
        e:SUB_FLOAT(1176262656, 1176262656, 0.0005555555690079927)
        e:at(8)
        e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1176261632, 1176262656, 1176260608)
        e:SUB_FLOAT(1176260608, 1176260608, 0.0016666667070239782)
        e:SUB_FLOAT(1176261632, 1176261632, 0.0011111111380159855)
        e:SUB_FLOAT(1176262656, 1176262656, 0.0005555555690079927)
        e:at(9)
        e:SET_GLOBAL_EFFECT_COLOR_MUL(1.0, 1176261632, 1176262656, 1176260608)
        e:jumped(9, 6)
      end
      e:at(9)
      e:SET_INT(10012, 60)
      e:SET_FLOAT(1176260608, 0.0)
      e:SET_FLOAT(1176261632, 0.0)
      -- loop +780..+840: jumps back with clock 9
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_MOVING_PARTICLES(20, 1, -1, 1176260608, 1176261632, 0)
        e:SUB_FLOAT(1176260608, 1176260608, 0.008333333767950535)
        e:jumped(12, 9)
      end
      e:at(12)
      e:SET_INT(10012, 933)
      -- loop +884..+920: jumps back with clock 12
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_MOVING_PARTICLES(20, 1, -1, 1176260608, 1176261632, 0)
        e:jumped(15, 12)
      end
      e:at(15)
      e:SET_INT(10012, 80)
      -- loop +964..+1048: jumps back with clock 15
      for _ = 1, e:intRegister(10012) do
        e:setIntRegister(10012, e:intRegister(10012) - 1)
        e:SPAWN_MOVING_PARTICLES(20, 1, -1, 1176260608, 1176261632, 0)
        e:ADD_FLOAT(1176260608, 1176260608, 0.009999999776482582)
        e:ADD_FLOAT(1176261632, 1176261632, 0.004999999888241291)
        e:jumped(18, 15)
      end
      -- loop +1072..+1108: jumps back with clock 18
      while true do
        e:tick()
        e:SPAWN_MOVING_PARTICLES(20, 1, -1, 1176260608, 1176261632, 0)
        e:jumped(21, 18)
      end
      e:at(4294967295)
      e:END()
  end,
}
