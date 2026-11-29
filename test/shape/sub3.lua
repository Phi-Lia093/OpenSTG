-- Subroutine 3 of the first stage, transcribed instruction for instruction.
--
-- This is the shape every subroutine is to be written in, so it is the one that settles the shape.
-- Each line is one instruction from the binary, in the order the binary has them, with the arguments
-- the binary holds. There is no `while`, no `repeat`, no `if`, and nothing is folded: a jump is
-- Lua's own `goto`, and a conditional is an instruction the game evaluates, not a branch the script
-- takes.
--
-- The offsets in the comments are the instruction's offset in this subroutine in the file. They are
-- what a label is named after, so a label can be found from the binary without a search.
--
--   +0     t=0     SET_ANM                            [0]
--   +16    t=0     SET_HITBOX_SIZE                    [24.0, 24.0, 32.0]
--   +40    t=0     SET_DEATH_ANM                      [768]
--   +56    t=0     SET_ANM                            [0]
--   +72    t=0     SET_MOVE_ANM                       [196608, 65540, 2]
--   +96    t=0     MOVE_DIR_TIME                      [60, 4, 1.5708, 2.8]
--   +124   t=60    RAND_FLOAT_ADD                     [1176260608, 1040583314, 1051168054]
--   +148   t=60    RAND_FLOAT_ADD                     [1176261632, 1061997773, 1071225242]
--   +172   t=60    MOVE_DIR_TIME                      [{0}, {1}]
--   +200   t=60    SPAWN_BULLET_PATTERN_SPREAD_AIMED  [393216, 2, 1, 2.0, 1.0, 0, 0.09817, 516]
--   +244   t=2060  UNIMP

return function(e)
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
  e:MOVE_DIR_TIME(0, 0, {r = 1176260608}, {r = 1176261632})
  e:SPAWN_BULLET_PATTERN_SPREAD_AIMED(393216, 2, 1, 2.0, 1.0, 0.0, 0.09817477315664291, 516)

  e:at(2060)
  e:UNIMP()
end
