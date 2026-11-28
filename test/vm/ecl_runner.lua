-- The interpreter that runs an ECL subroutine written in Lua, and reports what it did.
--
-- This is the thing under test. It runs a subroutine from a description like sub1_reference.lua
-- and writes one line per instruction executed, in the same form the game's own interpreter is
-- traced in, so the two can be compared without either of them being played.
--
-- How the pieces fit:
--
--   * A subroutine is a function that calls `e:INSTRUCTION(...)` once per instruction.
--
--   * `e:at(t)` waits until the clock reaches t. Everything between two `at`s happens at one time,
--     which is how the binary interpreter's run of same-time instructions is written here.
--
--   * The clock advances only when the subroutine waits for more than it has now, or when the
--     runner steps it. `e:JUMP` sets it, which is how a loop resets time.
--
--   * The calls do nothing but record. The point of this run is the sequence of instructions, not
--     their effect: the effect is what the game's own code does with them, and it is not here.
--
-- Usage, from the C++ side:
--   local runner = EclRunner.new()
--   runner:run(subFunction, steps, sink)

local EclRunner = {}
EclRunner.__index = EclRunner

function EclRunner.new()
    return setmetatable({
        clock = 0,
        -- Registers are the script's variables. Keyed by the number the script names them with,
        -- so a register that is only ever written and read within the script costs nothing.
        intRegisters = {},
        floatRegisters = {},
        -- What the script has done, as lines. The C++ side compares these with its own trace.
        log = {},
        -- Set by END; the runner stops when it is.
        finished = false,
    }, EclRunner)
end

-- Records one instruction. `time` is the clock it ran at, which is what the trace carries.
function EclRunner:record(name, ...)
    local parts = {}
    for i = 1, select('#', ...) do
        local value = select(i, ...)
        if type(value) == 'number' then
            -- Integers and floats are written differently so a reader can tell them apart: the
            -- game stores a word, and the same worth in each type is a different word.
            if math.type(value) == 'integer' then
                parts[#parts + 1] = string.format('%d', value)
            else
                parts[#parts + 1] = string.format('%.9g', value)
            end
        else
            parts[#parts + 1] = tostring(value)
        end
    end
    self.log[#self.log + 1] = string.format('t=%d %s(%s)', self.clock, name,
                                            table.concat(parts, ','))
end

function EclRunner:intRegister(id)
    local value = self.intRegisters[id]
    if value == nil then
        value = 0
        self.intRegisters[id] = value
    end
    return value
end

-- Registers named directly, for the loops a converted jump becomes.
--
-- A loop's counter is a register the script itself set just before the loop; the converted form
-- reads and decrements it, so the two need to be reachable without going through an instruction.
-- They do not record: they are the loop's bookkeeping, and the instruction that would have
-- recorded them is the jump, which the loop replaced.
function EclRunner:setIntRegister(id, value)
    self.intRegisters[id] = value
end

function EclRunner:floatRegister(id)
    local value = self.floatRegisters[id]
    if value == nil then
        value = 0.0
        self.floatRegisters[id] = value
    end
    return value
end

-- Waiting. A subroutine suspends here until the clock reaches t.
--
-- The coroutine is what makes this a wait rather than a jump: the runner resumes the subroutine
-- when the clock is right, and the subroutine continues where it left off.
function EclRunner:at(t)
    while self.clock < t do
        coroutine.yield()
    end
end

-- The instructions. Each records itself and does what the game's implementation does to the
-- enemy -- nothing here, because the enemy is the C++ side's to describe.
--
-- The set is the fifteen opcodes the first subroutine of the first stage uses. It grows as the
-- others are converted, and each addition is checked the same way: run it, compare the sequence.

function EclRunner:SET_ANM(script)
    self:record('SET_ANM', script)
end

function EclRunner:SET_HITBOX_SIZE(x, y, z)
    self:record('SET_HITBOX_SIZE', x, y, z)
end

function EclRunner:SET_DEATH_ANM(packed)
    self:record('SET_DEATH_ANM', packed)
end

function EclRunner:SET_ENEMY_CAN_DIE(value)
    self:record('SET_ENEMY_CAN_DIE', value)
end

function EclRunner:SET_DESPAWN_ON_OOB(value)
    self:record('SET_DESPAWN_ON_OOB', value)
end

function EclRunner:SET_HAS_NO_COLLISION(value)
    self:record('SET_HAS_NO_COLLISION', value)
end

function EclRunner:SET_GLOBAL_EFFECT_COLOR_MUL(r, g, b, a)
    self:record('SET_GLOBAL_EFFECT_COLOR_MUL', r, g, b, a)
end

function EclRunner:SPAWN_PARTICLES(kind, count, color)
    self:record('SPAWN_PARTICLES', kind, count, color)
end

function EclRunner:SET_INT(register, value)
    self.intRegisters[register] = value
    self:record('SET_INT', register, value)
end

function EclRunner:SET_FLOAT(register, value)
    self.floatRegisters[register] = value
    self:record('SET_FLOAT', register, value)
end

-- Counts a register down and, while it is above zero, goes back to `target`.
--
-- The binary form falls through into a jump: it decrements, and if the result is still positive it
-- carries on as a jump. So the counter reaching zero is what ends a loop, and the jump happens on
-- every other pass.
function EclRunner:DEC_JUMP(clock, target, register)
    local value = self:intRegister(register) - 1
    self.intRegisters[register] = value
    self:record('DEC_JUMP', clock, target, value)
    if value > 0 then
        self.clock = clock
        -- The jump is expressed as an offset from this instruction in the binary. The description
        -- has already turned it into a target offset in the subroutine, and the C++ side knows
        -- where that is.
        coroutine.yield('jump', target)
    end
end

function EclRunner:JUMP(clock, target)
    self:record('JUMP', clock, target)
    self.clock = clock
    coroutine.yield('jump', target)
end

function EclRunner:SUB_FLOAT(register, left, right)
    local result = left - right
    self.floatRegisters[register] = result
    self:record('SUB_FLOAT', register, left, right)
end


function EclRunner:SPAWN_MOVING_PARTICLES(kind, count, color, x, y, z)
    self:record('SPAWN_MOVING_PARTICLES', kind, count, color, x, y, z)
end

function EclRunner:ADD_FLOAT(register, left, right)
    local result = left + right
    self.floatRegisters[register] = result
    self:record('ADD_FLOAT', register, left, right)
end


-- A point where an endless loop gives up its turn.
--
-- A loop with no exit has to suspend somewhere or it never returns to the runner, and the runner
-- is what advances time. t only suspends when the clock is behind the time asked for, so a loop
-- whose clock never moves needs this instead: it always suspends, and the runner resumes it after
-- advancing the clock by one.

-- The jump that closes a converted loop.
--
-- In the binary the jump is an instruction like any other: it decrements its counter, sets the
-- clock, moves the cursor and is recorded. A loop in Lua has no such instruction, so the object is
-- named here to keep it visible -- the trace of the game has one line per pass and so must this.
function EclRunner:jumped(time, clock)
    -- Recorded at the instruction's own time, not the clock's, for the same reason the game does:
    -- the clock is set by the jump and the record is of the jump, which happened at its own time.
    local saved = self.clock
    self.clock = time
    self:record('DEC_JUMP', clock)
    self.clock = saved
end

function EclRunner:tick()
    coroutine.yield('tick', 0)
end


function EclRunner:MOVE_DIR_TIME(duration, angleRegister, angle, speed, accel)
    self:record('MOVE_DIR_TIME', duration, angleRegister, angle, speed, accel)
end

function EclRunner:SET_MOVE_ANM(defaults, farLeft, farRight, left, right)
    self:record('SET_MOVE_ANM', defaults, farLeft, farRight, left, right)
end

-- A random float added to a constant, written to a register.
--
-- The game draws from its own generator, which is part of the run and not of the script: two runs
-- of the same stage differ. The value here is a stand-in with the right shape, and the comparison
-- treats it as such -- what is being checked is that the instruction happens, at the right time,
-- with the right arguments, not that the same number comes out.
function EclRunner:RAND_FLOAT_ADD(register, range, add)
    self:record('RAND_FLOAT_ADD', register, range, add)
end


-- Firing. Nine opcodes share one body in the game, differing only in how the bullets are aimed;
-- the mode is the opcode's own number, which is what im carries here.
--
-- Nothing is spawned: the game's bullet manager is not here. The instruction is recorded with the
-- arguments it was given, which is what the comparison checks -- that the script asks for the same
-- bullets, spread the same way, with the same speeds and angles, at the same moment.
function EclRunner:fire(opcodeName, sprite, count1, count2, speed1, speed2, angle1, angle2, delay)
    self:record(opcodeName, sprite, count1, count2, speed1, speed2, angle1, angle2, delay)
end

function EclRunner:SPAWN_BULLET_PATTERN_SPREAD_AIMED(...)
    local sprite, count1, count2, speed1, speed2, angle1, angle2, delay = ...
    self:fire('SPAWN_BULLET_PATTERN_SPREAD_AIMED', sprite, count1, count2, speed1, speed2, angle1,
              angle2, delay)
end

function EclRunner:END()
    self:record('END')
    self.finished = true
    coroutine.yield('end', 0)
end

-- Runs a subroutine for at most `steps` clock advances, stopping when it ends.
--
-- Jumps are the reason this is a loop rather than a straight run: a subroutine that jumps back
-- would never return, and the runner has to decide how far to let it go. `steps` is in clock
-- ticks, so a loop that only jumps -- advancing no time -- needs a bound of its own.
function EclRunner:run(script, steps, maxJumps)
    maxJumps = maxJumps or 10000
    self.finished = false
    self.clock = 0
    self.intRegisters = {}
    self.floatRegisters = {}
    self.log = {}

    local routine = coroutine.create(script)
    local jumps = 0

    -- Resume until the subroutine waits for time, jumps, or ends.
    --
    -- A subroutine that runs off the end of its function is dead; resuming it again is an error
    -- rather than a wait, so the state is checked first and reported as the end.
    local function settle()
        if coroutine.status(routine) == 'dead' then
            self.finished = true
            return 'end', 0
        end
        local ok, kind, target = coroutine.resume(routine, self)
        if not ok then
            error('subroutine failed: ' .. tostring(kind))
        end
        return kind, target
    end

    local kind, target = settle()
    local ticks = 0

    while not self.finished and ticks < steps do
        if kind == 'jump' then
            jumps = jumps + 1
            if jumps > maxJumps then
                break
            end
            -- Jumping does not advance time; the subroutine lands somewhere and continues.
            kind, target = settle()
        else
            -- The subroutine is waiting for a later time.
            self.clock = self.clock + 1
            ticks = ticks + 1
            kind, target = settle()
        end
    end

    return self.log
end

return EclRunner
