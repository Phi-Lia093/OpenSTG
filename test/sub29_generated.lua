-- ecldata1.ecl sub 29: 55 instructions
-- from test/ecl_to_lua_flow.py; jumps are expressed as Lua loops

return {
  [29] = function(e)
      e:at(0)
      e:SET_FLOAT(1176290304, 192.0)
      e:SET_FLOAT(1176291328, 140.0)
      e:JUMP_IF_NEQ(10016, 2, 120, 328)
      e:SET_SHOOT_INTERVAL(0)
      e:REMOVE_ALL_ENEMIES()
      e:SET_BULLET_SOUND(-1, -1)
      e:SET_CAN_BE_DAMAGED(0)
      e:SET_SHOOT_OFFSET(0, 0, 0)
      e:SET_TIMER_CALLBACK_THRESHOLD(2280)
      e:BIND_TIMER_CALLBACK_TO_DEATH()
      e:SET_TIMER(0)
      e:SET_INT(10015, 0)
      e:MOVE_POS_TIME(120, 4, 1176290304, 1176291328, 0)
      e:BEGIN_SPELLCARD(3, 775893051, -567681237, -232184023, -131478231, 707339049, -601099735, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766, -1431655766)
      e:at(120)
      e:SET_CAN_BE_DAMAGED(1)
      e:SET_INVINCIBILITY_TIMER(60)
      -- jump +348 -> +648, clock 240: skips +348..+648
      e:at(240)
      e:SET_DEATH_TYPE(1)
      e:SET_DEATH_CALLBACK_SUB(27)
      e:SET_TIMER_CALLBACK_SUB(28)
      -- loop +696..+1252: jumps back with clock 240
      while true do
        e:tick()
        e:SET_INT(10037, 20)
        e:SET_INT(10038, 4)
        e:SUB_CALL(2)
        e:SET_FLOAT(1176290304, 1176281088)
        e:GET_EXIT_ANGLE(1176260608, -1068953637, 1078530011)
        e:MOVE_DIR_TIME(60, 4, 1176260608, 1.25)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:ADD_FLOAT(1176290304, 1176290304, 0.2617993950843811)
        e:at(300)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:ADD_FLOAT(1176290304, 1176290304, 0.2617993950843811)
        e:at(360)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:GET_EXIT_ANGLE(1176260608, -1068953637, 1078530011)
        e:MOVE_DIR_TIME(60, 4, 1176260608, 1.25)
        e:SUB_FLOAT(1176290304, 1176290304, 1.3089969158172607)
        e:at(420)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:ADD_FLOAT(1176290304, 1176290304, 0.2617993950843811)
        e:at(480)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:ADD_FLOAT(1176290304, 1176290304, 0.2617993950843811)
        e:at(540)
        e:SPAWN_ENEMY_REL(30, 0, 0, 0, 1, -2, 10)
        e:INC(10015)
        e:jumped(580, 240)
      end
      e:END()
  end,
}

-- skipped ranges, which the script cannot reach by any path:
--   +348..+648
