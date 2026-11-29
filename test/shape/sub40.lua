-- Subroutine 40 of the first stage, transcribed instruction for instruction.
--
-- The one that settles how a call is written, because `SUB_CALL` and `SUB_RET` are the only part of
-- ECL that ANM has no equivalent for and therefore the only part that cannot be copied from it.
--
--   +0     t=0     SET_INT          [10037, 30]
--   +20    t=0     SET_INT          [10038, 4]
--   +40    t=0     SUB_CALL         [2]
--   +56    t=0     SET_ANM          [137]
--   +72    t=0     SPAWN_ENEMY_REL  [41, 0, 0, 0, 1, -2, 0]
--   +112   t=0     ADD_FLOAT        [1176290304, 1176290304, 1074137746]
--   +136   t=0     NORMALIZE_ANGLE  [1176290304]
--   +152   t=0     SPAWN_ENEMY_REL  [41, 0, 0, 0, 1, -2, 0]
--   +192   t=0     ADD_FLOAT        [1176290304, 1176290304, 1074137746]
--   +216   t=0     NORMALIZE_ANGLE  [1176290304]
--   +232   t=0     SPAWN_ENEMY_REL  [41, 0, 0, 0, 1, -2, 0]
--   +272   t=120   GET_EXIT_ANGLE   [1176260608, -1068953637, 1078530011]
--   +296   t=120   MOVE_DIR_TIME    [90, 4, 1176260608, 1058642330]
--   +324   t=240   SUB_RET
--
-- The call is a call. It reads the same as one, it returns where the instruction after it is, and
-- the caller's clock resumes at the value it had when the call was made -- which is the whole of
-- what `savedContextStack` does in the interpreter, and what a coroutine per call gives for free.

return function(e)
  e:at(0)
  e:SET_INT(10037, 30)
  e:SET_INT(10038, 4)
  e:SUB_CALL(2)
  e:SET_ANM(137)
  e:SPAWN_ENEMY_REL(41, 0, 0, 0, 1, -2, 0)
  e:ADD_FLOAT(1176290304, {r = 1176290304}, 1074137746)
  e:NORMALIZE_ANGLE(1176290304)
  e:SPAWN_ENEMY_REL(41, 0, 0, 0, 1, -2, 0)
  e:ADD_FLOAT(1176290304, {r = 1176290304}, 1074137746)
  e:NORMALIZE_ANGLE(1176290304)
  e:SPAWN_ENEMY_REL(41, 0, 0, 0, 1, -2, 0)

  e:at(120)
  e:GET_EXIT_ANGLE(1176260608, -1068953637, 1078530011)
  e:MOVE_DIR_TIME(90, 4, {r = 1176260608}, 1058642330)

  e:at(240)
  e:SUB_RET()
end
