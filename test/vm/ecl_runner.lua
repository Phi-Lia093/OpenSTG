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
-- Every method is on the table itself, so a plain lookup is what the metatable falls back to.
EclRunner.__index = EclRunner

-- An instruction whose difficulty mask is not every difficulty, written as `op(mask, name, ...)`.
--
-- Recorded whether or not the difficulty runs it, because that is what the game does: its trace line
-- is written before the mask is tested, so a skipped instruction still appears in the sequence. Only
-- the effect is conditional, and that is `runsOn`.
function EclRunner:op(mask, name, ...)
    if not self:runsOn(mask) then
        self:record(name, ...)
        return
    end
    local method = self[name]
    if method then
        return method(self, ...)
    end
    self:record(name, ...)
end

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

-- Reads an argument that may name a register.
--
-- The converter writes `{r = N}` for an argument that is a register rather than a value, the same
-- way the animation scripts do. The register's number is what gets recorded -- that is what the
-- file holds and what the game's trace shows -- but what an instruction acts on is the register's
-- contents, so the two are separated here.
function EclRunner:derefInt(value)
    if type(value) == 'table' then
        return self:intRegister(value.r)
    end
    return value
end

-- A literal argument arrives as the word the file holds. For an int instruction that word is the
-- value; for a float one it is the bit pattern, and comparing it as an integer compares 90.0's
-- pattern against a float -- true where the game says false. The conversion is the same one
-- `derefFloat` does for a register, applied to a constant.
local function wordAsFloat(word)
    return string.unpack('<f', string.pack('<I4', word & 0xFFFFFFFF))
end

-- The number a float instruction means by a word.
--
-- A float instruction writes its register reference as a float, so 10000 is stored as 0x461c5000.
-- The original resolves it with `GetFloatVarValue(args[i].f)`, which reads the word as a float and
-- takes that number. Doing the same here keeps the write side and the read side naming the same
-- register: without it, `RAND_FLOAT_ADD` wrote 1176260608 and the comparison that followed read it
-- back as 10000, and the two are different slots.
local function asFloatRegister(word)
    if type(word) ~= 'number' then
        return word
    end
    if word > 0x40000000 or word < -0x40000000 then
        return math.floor(wordAsFloat(word))
    end
    return word
end

function EclRunner:derefFloat(value)
    if type(value) == 'table' then
        return self:floatRegister(asFloatRegister(value.r))
    end
    return value
end

-- Whether an instruction runs on this difficulty.
--
-- Every instruction carries a mask of the difficulties it belongs to, and the game skips it when the
-- mask shares no bit with the difficulty being played: 255 is everywhere, 1 is Easy only. The game
-- still reports a skipped instruction -- its trace line is written before the test -- so the runner
-- reports it too, and only the effect is conditional.
function EclRunner:runsOn(skip)
    return skip == nil or (skip & self.difficultyMask) ~= 0
end

-- Calls an instruction under a difficulty, reporting it either way.
--
-- `e:only(4).ADD(a, b, c)` is `ADD` that only takes effect on Hard. The proxy reports what it was
-- given before deciding, which is the order the game does it in.
function EclRunner:only(skip)
    local runner = self
    return setmetatable({}, {
        __index = function(_, name)
            -- Called with a dot, not a colon: `e:only(3).RAND(a, b, c)` has no receiver to pass,
            -- so the arguments are the instruction's own and the runner is the closure's.
            return function(...)
                if runner:runsOn(skip) then
                    return runner[name](runner, ...)
                end
                -- Skipped: the instruction is still part of the trace.
                runner:record(name, ...)
            end
        end,
    })
end

-- The game's random number generator, reproduced exactly.
--
-- It is a small linear generator over a sixteen-bit seed, and its whole state is that seed, so a
-- script drawing from it can be run again: the same seed gives the same numbers. Copying it is what
-- lets a random instruction be compared at all -- with a stand-in value the comparison would agree
-- on the instruction and differ at the first thing the script did with the number.
--
-- The arithmetic is written to wrap at sixteen bits, which is what the game's do: the seed is a
-- u16 and every step is masked.
local function nextSeed(seed)
    local stepped = ((seed ~ 0x9630) - 0x6553) & 0xFFFF
    local next_ = ((((stepped & 0xC000) >> 14) + stepped * 4) & 0xFFFF)
    -- The game returns the seed it has just moved to, not the intermediate.
    return next_
end

function EclRunner:randomU16()
    self.seed = nextSeed(self.seed)
    self.generationCount = self.generationCount + 1
    return self.seed
end

function EclRunner:randomU32()
    local high = self:randomU16()
    local low = self:randomU16()
    return (high << 16) | low
end

function EclRunner:randomFloat()
    return self:randomU32() / 4294967296.0
end

-- Records one instruction. `time` is the clock it ran at, which is what the trace carries.
-- The 32-bit word a Lua number stands for.
--
-- The two interpreters are compared line by line, so they have to write a number the same way. The
-- original records the word the file holds: an integer's value, or a float's bit pattern. A float is
-- turned back into that pattern here, which is what makes a position set to 32.0 read as
-- 1107296256 on both sides rather than as 32 and 1107296256.
local function asWord(value)
    if math.type(value) == 'integer' then
        return value & 0xFFFFFFFF
    end
    local packed = string.pack('<f', value)
    return string.unpack('<I4', packed)
end

-- The same word read as a signed 32-bit integer, which is how the original prints it.
local function asSigned(word)
    if word >= 0x80000000 then
        return word - 0x100000000
    end
    return word
end

function EclRunner:record(name, ...)
    local parts = {}
    -- Trailing nils are dropped. A method is written with as many parameters as the largest form of
    -- its instruction takes, and a shorter instruction then arrives with the rest absent; the
    -- original reports only the words in the file, so a `nil` would be a difference that is not one.
    local count = select('#', ...)
    while count > 0 and select(count, ...) == nil do
        count = count - 1
    end

    for i = 1, count do
        local value = select(i, ...)
        if type(value) == 'number' then
            -- Signed, because the original prints the word with %d: -1 and 4294967295 are the same
            -- word, and the two sides have to spell it the same way to be compared.
            parts[#parts + 1] = string.format('%d', asSigned(asWord(value)))
        elseif type(value) == 'table' then
            -- A register reference records the register's number: that is what the file holds and
            -- what the game's trace shows, not the value the register happened to have.
            parts[#parts + 1] = string.format('%d', value.r or 0)
        else
            parts[#parts + 1] = tostring(value)
        end
    end
    -- The subroutine is part of the record. An instruction's offset is measured from the start of
    -- its own subroutine, and a call begins again at zero, so a trace that named only the
    -- instruction could not tell a callee's first instruction from the entry instruction of the
    -- whole script.
    self.log[#self.log + 1] = string.format('s=%d depth=%d t=%d %s(%s)', self.currentSub or 0,
                                            self.callDepth, self.clock, name,
                                            table.concat(parts, ','))
end

-- Registers, by the category their number puts them in.
--
-- The numbers are not arbitrary: ECL_VAR_LOCAL_INT1_1 is 10000 and the read-only facts about the
-- game start at 10016, so a script's variables are named by a number whose range says what kind of
-- variable it is. Three kinds matter to the runner:
--
--   10000..10015  local to the subroutine that names them; a call gets its own
--   10016..10028  not variables at all: the difficulty, the player's position, the clock
--   10029..10036  shared by every subroutine of one enemy -- a caller's value is the callee's
--   10037..       shared by the whole run
--
-- Keeping them in one table made a value written in one category visible from another, which is
-- what a subroutine's counter appeared to be: set in the caller, read as zero in the callee.
local LOCAL_FIRST, LOCAL_LAST = 10000, 10015
local SHARED_FIRST = 10029

function EclRunner:registerTable(id)
    if id >= LOCAL_FIRST and id <= LOCAL_LAST then
        -- Local to this call, so it lives on the frame rather than on the runner.
        if not self.localInts then
            self.localInts = {}
            self.localFloats = {}
        end
        return self.localInts
    end
    return self.intRegisters
end

function EclRunner:floatTable(id)
    -- The key a float instruction means, so that a write and a later read name the same slot.
    id = asFloatRegister(id)
    if id >= LOCAL_FIRST and id <= LOCAL_LAST then
        if not self.localFloats then
            self.localInts = {}
            self.localFloats = {}
        end
        return self.localFloats
    end
    return self.floatRegisters
end

-- The variables that are not variables: they are the game's own facts, read by a script that tests
-- them. A script branches on the difficulty, on where the player is, on the clock; the interpreter
-- answers each from the game rather than from a register, and a comparison has to answer the same
-- way or every branch that tests one goes the wrong way.
--
-- Ranges, from the enum in EclManager.hpp:
--   10016 difficulty   10017 rank        10018..10020 enemy position
--   10021..10023 player position        10024 angle to the player
--   10025 current time 10026 distance    10027 life  10028 shot type
local READ_ONLY_FIRST, READ_ONLY_LAST = 10016, 10028

-- The same facts read as floats. A position is a float in the game, and a script that copies 10018
-- into a register is asking for where the enemy is, not for the number of the variable.
function EclRunner:readOnlyFloat(id)
    if id == 10016 then
        return (self.difficulty or 0) + 0.0
    elseif id == 10017 then
        return (self.rank or 16) + 0.0
    elseif id == 10018 then
        return (self.enemyPos or { x = 192.0, y = 384.0 }).x
    elseif id == 10019 then
        return (self.enemyPos or { x = 192.0, y = 384.0 }).y
    elseif id == 10021 then
        return self.playerPos.x
    elseif id == 10022 then
        return self.playerPos.y
    elseif id == 10025 then
        return self.clock + 0.0
    end
    return 0.0
end

function EclRunner:readOnlyInt(id)
    if id == 10016 then
        return self.difficulty or 0
    elseif id == 10017 then
        -- The game's rank, which rises with the player's score. A recording played one way; the
        -- stand-in is the middle of the range, where the difficulty's own setting starts.
        return self.rank or 16
    elseif id == 10018 then
        return math.floor((self.enemyPos or { x = 192.0, y = 384.0 }).x)
    elseif id == 10019 then
        return math.floor((self.enemyPos or { x = 192.0, y = 384.0 }).y)
    elseif id == 10021 then
        return math.floor(self.playerPos.x)
    elseif id == 10022 then
        return math.floor(self.playerPos.y)
    elseif id == 10025 then
        return self.clock
    end
    return 0
end

function EclRunner:intRegister(id)
    if id >= READ_ONLY_FIRST and id <= READ_ONLY_LAST then
        return self:readOnlyInt(id)
    end
    local table_ = self:registerTable(id)
    local value = table_[id]
    if value == nil then
        value = 0
        table_[id] = value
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
    -- The game's own facts are not written by a script: a write to one is ignored, the way the
    -- interpreter's pointer lookup returns the game's field for reading.
    if id >= READ_ONLY_FIRST and id <= READ_ONLY_LAST then
        return
    end
    self:registerTable(id)[id] = value
end

function EclRunner:floatRegister(id)
    -- The game's own facts are read as floats too: 10018 is the enemy's x, and a script that
    -- copies it into a register means the position, not the number 10018.
    if id >= READ_ONLY_FIRST and id <= READ_ONLY_LAST then
        return self:readOnlyFloat(id)
    end
    -- Which table, by the same rule the write side uses: a number local to this call lives on the
    -- frame, and reading the shared table instead would find nothing a callee had just written.
    local store = self:floatTable(id)
    local value = store[id]
    if value == nil then
        value = 0.0
        store[id] = value
    end
    return value
end

-- An opcode the format does not name.
--
-- The interpreter's switch has no default clause of its own for these, so an unknown opcode falls
-- through and the script carries on: it is recorded, and nothing happens. Zero is one of them --
-- the enum starts at one -- and a few of the later stages use it as a no-operation.
function EclRunner:OP0(...)
    -- Reported under the name the original gives an opcode it has no name for.
    self:record('?', ...)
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

-- Puts the clock back to where a jump sets it.
--
-- A loop in ECL does not wait for the clock to come round again: the jump sets it outright, which
-- can be earlier than where the body just came from. `at` only ever waits forward, so the loop's
-- own clock has to be assigned rather than waited for, or the second pass would carry on from the
-- last time the first pass reached.
function EclRunner:setClock(t)
    self.clock = t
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
    self:registerTable(register)[register] = self:derefInt(value)
    self:record('SET_INT', register, value)
end

function EclRunner:SET_FLOAT(register, value)
    -- The key is what the register *is*, not the word that named it.
    --
    -- A float instruction stores its register reference as a float, so 10000 arrives as the word
    -- 0x461c5000. Reading one already converts it -- `derefFloat` does -- and writing has to
    -- convert it the same way, or a script writes to the slot named 1176260608 and then reads the
    -- slot named 10000, which is empty.
    local key = asFloatRegister(register)
    self:floatTable(key)[key] = self:derefFloat(value)
    self:record('SET_FLOAT', register, value)
end

-- Counts a register down and, while it is above zero, goes back to `target`.
--
-- The binary form falls through into a jump: it decrements, and if the result is still positive it
-- carries on as a jump. So the counter reaching zero is what ends a loop, and the jump happens on
-- every other pass.
-- The count-down jump: decrement, and take the jump only while the count is still above zero.
--
-- Its arguments are the instruction's own -- the clock, the distance, the register -- and what it
-- does is the same instruction the binary has. Whether it moved is remembered rather than acted on,
-- because the move is the `goto` the script was written with.
function EclRunner:DEC_JUMP(clock, distance, register)
    self:record('DEC_JUMP', clock, distance, register)
    local id = register.r or register
    local value = self:intRegister(id) - 1
    self:registerTable(id)[id] = value
    self.jumped = value > 0
end

function EclRunner:JUMP(clock, target)
    self:record('JUMP', clock, target)
    self.clock = clock
    coroutine.yield('jump', target)
end

function EclRunner:SUB_FLOAT(register, left, right)
    self:record('SUB_FLOAT', register, left, right)
left = self:derefFloat(left)
    right = self:derefFloat(right)
    local result = left - right
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result

end


function EclRunner:SPAWN_MOVING_PARTICLES(kind, count, color, x, y, z)
    self:record('SPAWN_MOVING_PARTICLES', kind, count, color, x, y, z)
end

function EclRunner:ADD_FLOAT(register, left, right)
    self:record('ADD_FLOAT', register, left, right)
left = self:derefFloat(left)
    right = self:derefFloat(right)
    local result = left + right
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result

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
function EclRunner:jumped(name, time, ...)
    -- Recorded at the instruction's own time, not the clock's, for the same reason the game does:
    -- the clock is set by the jump and the record is of the jump, which happened at its own time.
    --
    -- The arguments are the instruction's whole argument list, because the comparison is line by
    -- line against the original and it reports the words the file holds.
    local saved = self.clock
    self.clock = time
    self:record(name, ...)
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
range = self:derefFloat(range)
    add = self:derefFloat(add)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = self:randomFloat() * range + add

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

-- Calling another subroutine.
--
-- The binary pushes the whole context -- where it was, how far through, and the local variables --
-- and switches to the callee. In Lua none of that has to be saved by hand: calling a function
-- nests the coroutine, and the caller's state is the caller's own frame, untouched while the callee
-- runs. SUB_RET is the return, and the only thing left to describe is which variables are whose.
--
-- A subroutine's locals are per call. Two enemies running the same subroutine, or one enemy calling
-- it twice, do not share them, which is why the runner keeps a stack of tables rather than one.
function EclRunner:SUB_CALL(subId)
    local callee = self.subs[subId]
    if not callee then
        -- A call to a subroutine that does not exist is a fault in the file, and the trace of the
        -- game would show it as an instruction that did nothing.
        self:record('SUB_CALL', subId)
        return
    end
    self:record('SUB_CALL', subId)
    self.callDepth = self.callDepth + 1
    -- A call gets its own locals, its own identity, and its own clock.
    --
    -- The clock is the part that is easy to miss: a subroutine's instructions carry times measured
    -- from its own start, and the interpreter numbers them that way because a call resets the
    -- clock to zero. Carrying the caller's clock into the callee makes every instruction run late
    -- by however long the caller had been going.
    local savedInts, savedFloats = self.localInts, self.localFloats
    local savedSub, savedClock = self.currentSub, self.clock
    self.localInts, self.localFloats = {}, {}
    self.currentSub = subId
    self.clock = 0

    -- The caller is suspended here and the callee takes its turn. A plain call would run the callee
    -- to completion before the caller moved on, which is not what happens: a callee can wait for a
    -- clock of its own, and while it waits the frame is over.
    coroutine.yield({ call = subId })

    -- Reached when the callee returns: the caller carries on at the instruction after the call, at
    -- the clock it had when it made it.
    self.localInts, self.localFloats = savedInts, savedFloats
    self.currentSub = savedSub
    self.clock = savedClock
    self.callDepth = self.callDepth - 1
end

function EclRunner:SUB_RET()
    self:record('SUB_RET')
    -- Unwinds the callee. The caller's `SUB_CALL` resumes with the state it suspended with, which is
    -- what makes the caller continue at the instruction after the call.
    coroutine.yield({ ret = true })
end


-- The test a conditional jump makes, as a value rather than a jump.
--
-- In the binary the instruction moves the cursor when the comparison holds. In Lua it is the
-- condition of an `if`, so what has to come back is the answer -- and the block that follows is
-- written under the opposite, because it is the block the jump skips.
--
-- The comparison itself is not recorded. The jump it replaces is, by the block it guarded never
-- having run; recording it as well would put a line in the trace that the game's own trace has only
-- when the jump is taken.
-- The number a word stands for, read as the type the instruction says it is.
--
function EclRunner:compare(left, test, right, opcodeName, isFloat, ...)
    -- The comparison is recorded, because in the binary it is an instruction like any other: the
    -- trace has a line for it whether or not it jumps, and the block it skipped simply does not
    -- appear. Recording it only when it jumps would lose a line per pass.
    --
    -- It is recorded with the words the file holds, which is four for a conditional jump: the two
    -- that are compared, the time the jump sets, and where it goes. The last two decide nothing
    -- about this comparison -- they are how the script is written, not what it tests -- but the
    -- original writes them down and the comparison is line by line.
    if opcodeName then
        self:record(opcodeName, left, right, ...)
    end

    -- The comparison is of the values, so a register among the arguments is read.
    --
    -- Which table to read depends on the instruction: the FLOAT variants compare floats and the
    -- others compare ints, and a register number means one of them. Reading whichever table has an
    -- entry would find the int table's default of zero for a float instruction, and a value the
    -- script had set would be invisible.
    local function value(argument)
        if type(argument) == 'table' then
            if isFloat then
                return self:floatRegister(argument.r)
            end
            return self:intRegister(argument.r)
        end
        -- A literal: an integer or a float's bit pattern, depending on the instruction.
        if isFloat and type(argument) == 'number' and math.type(argument) == 'integer' then
            return wordAsFloat(argument)
        end
        return argument
    end

    left = value(left)
    right = value(right)

    if test == '==' then
        return left == right
    elseif test == '~=' then
        return left ~= right
    elseif test == '<' then
        return left < right
    elseif test == '<=' then
        return left <= right
    elseif test == '>' then
        return left > right
    elseif test == '>=' then
        return left >= right
    end
    return false
end

function EclRunner:SUB(register, left, right)
    self:record('SUB', register, left, right)
left = self:derefInt(left)
    right = self:derefInt(right)
    local result = left - right
    self:registerTable(register)[register] = result

end

function EclRunner:MUL(register, left, right)
    self:record('MUL', register, left, right)
left = self:derefInt(left)
    right = self:derefInt(right)
    local result = left * right
    self:registerTable(register)[register] = result

end

function EclRunner:DIV(register, left, right)
    -- Recorded as given: the original reports the words the file holds, which for these arguments
    -- are register numbers. It never resolves them, because it does not need to.
    self:record('DIV', register, left, right)
    left = self:derefInt(left)
    right = self:derefInt(right)
    -- The game divides ints, where a zero divisor is undefined behaviour. Answering zero keeps the
    -- run going and makes the difference visible in the log rather than crashing the comparison.
    local result = right == 0 and 0 or math.floor(left / right)
    self:registerTable(register)[register] = result
end

function EclRunner:MOD(register, left, right)
    self:record('MOD', register, left, right)
left = self:derefInt(left)
    right = self:derefInt(right)
    local result = right == 0 and 0 or (left % right)
    self:registerTable(register)[register] = result

end

function EclRunner:MUL_FLOAT(register, left, right)
    self:record('MUL_FLOAT', register, left, right)
left = self:derefFloat(left)
    right = self:derefFloat(right)
    local result = left * right
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result

end

function EclRunner:DIV_FLOAT(register, left, right)
    self:record('DIV_FLOAT', register, left, right)
left = self:derefFloat(left)
    right = self:derefFloat(right)
    local result = right == 0.0 and 0.0 or (left / right)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result

end

-- Wraps an angle into the range the game keeps angles in.
--
-- The game's angles are in [-pi, pi]; anything outside is brought back by whole turns. A value
-- outside that range compares differently against every threshold a script tests it with, so this
-- is not cosmetic.
function EclRunner:NORMALIZE_ANGLE(register)
    local value = self:floatRegister(register)
    local twoPi = 2 * math.pi
    local result = value - twoPi * math.floor((value + math.pi) / twoPi)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result
    self:record('NORMALIZE_ANGLE', register)
end

-- A random integer in a range, plus a constant.
--
-- The game draws from its own generator, so two runs differ. What the comparison checks is that the
-- instruction happens at the right moment with the right arguments, not that the same number comes
-- out; a fixed stand-in keeps the rest of the script's arithmetic comparable, which a random one
-- would not.
function EclRunner:RAND_ADD(register, range, add)
    self:record('RAND_ADD', register, range, add)
range = self:derefInt(range)
    add = self:derefInt(add)
    local value = (range ~= 0 and (self:randomU32() % (range & 0xFFFFFFFF)) or 0) + add
    self:registerTable(register)[register] = value

end


-- An instruction the game itself does not implement. It appears in the files and the interpreter
-- treats it as a fault; here it is recorded and the run continues, so that the rest of the script
-- can still be compared.
function EclRunner:UNIMP()
    self:record('UNIMP')
end


function EclRunner:ADD(register, left, right)
    self:record('ADD', register, left, right)
left = self:derefInt(left)
    right = self:derefInt(right)
    local result = left + right
    self:registerTable(register)[register] = result

end

function EclRunner:RAND(register, range)
    self:record('RAND', register, range)
range = self:derefInt(range)
    local value = range ~= 0 and (self:randomU32() % (range & 0xFFFFFFFF)) or 0
    self:registerTable(register)[register] = value

end

function EclRunner:RAND_SIGN_FLOAT(register, value)
    self:record('RAND_SIGN_FLOAT', register, value)
value = self:derefFloat(value)
    local sign = (self:randomU16() & 1) ~= 0 and 1.0 or -1.0
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = sign * value

end


function EclRunner:RAND_FLOAT(register, range)
    self:record('RAND_FLOAT', register, range)
range = self:derefFloat(range)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = self:randomFloat() * range

end

-- The angle for an enemy to leave along, which depends on which side of it the player is on.
--
-- This is the one instruction whose result depends on where the player was standing, so a run has
-- to be told: the game's trace records the enemy's position on every line but not the player's, and
-- the two sides can only agree about this number if they both use the same one. The default is the
-- playfield's centre, which is what a comparison that does not care about it should use.
function EclRunner:GET_EXIT_ANGLE(register, enemyX, ...)
    -- Recorded as given, all three words: the register it writes and the two it reads.
    self:record('GET_EXIT_ANGLE', register, enemyX, ...)
    local half = math.pi / 2.0
    local value
    -- The enemy's own x comes from the script's view of it, which the runner does not hold; the
    -- playfield's middle is the stand-in, the same as the player's.
    enemyX = enemyX or 192.0
    if self.playerPos.x < enemyX then
        value = self:randomFloat() * half + 3 * math.pi / 4
    else
        value = self:randomFloat() * half - math.pi / 4
    end
    -- Wrapped into [-pi, pi], the range the game keeps angles in.
    local twoPi = 2 * math.pi
    value = value - twoPi * math.floor((value + math.pi) / twoPi)
    self:floatTable(register)[register] = value
end


-- The asynchronous interpolators, and the extension instructions.
--
-- An interpolator is set up once and then advanced by the frame, every frame, whether or not the
-- script is running: it is not part of the instruction stream after the instruction that starts it.
-- So the instruction is recorded here and the movement it causes is the game's, which the runner
-- does not model -- the comparison is of what the script asks for.
function EclRunner:INIT_INTERP(...)
    -- Eight words: the tag, then seven parameters that become a register block. The block is what
    -- the later instructions read, so they are recorded as they arrive.
    self:record('INIT_INTERP', ...)
end

function EclRunner:SET_EX_INS(...)
    self:record('SET_EX_INS', ...)
end

function EclRunner:RUN_EX_INS(...)
    self:record('RUN_EX_INS', ...)
end

function EclRunner:SET_MOVE_INTERP_TIMER_POLAR(...)
    self:record('SET_MOVE_INTERP_TIMER_POLAR', ...)
end

function EclRunner:SET_BULLET_RANK_PARAMS(...)
    self:record('SET_BULLET_RANK_PARAMS', ...)
end


function EclRunner:SPAWN_ENEMY_ABS(...)
    self:record('SPAWN_ENEMY_ABS', ...)
end

function EclRunner:SPAWN_LASER_PATTERN_FIXED(...)
    self:record('SPAWN_LASER_PATTERN_FIXED', ...)
end

function EclRunner:STOP_LASER(...)
    self:record('STOP_LASER', ...)
end

function EclRunner:SET_LASER_IDX(...)
    self:record('SET_LASER_IDX', ...)
end

function EclRunner:SPAWN_ITEM(...)
    self:record('SPAWN_ITEM', ...)
end

-- A signed value drawn from the generator: +1 or -1 times the magnitude.
function EclRunner:RAND_SIGN(register, magnitude)
    self:record('RAND_SIGN', register, magnitude)
magnitude = self:derefInt(magnitude)
    local sign = (self:randomU16() & 1) ~= 0 and 1 or -1
    self:registerTable(register)[register] = sign * magnitude

end

-- A value the game holds about a boss. The runner answers zero: what a script does with it is not
-- this instruction's meaning, and the comparison records that the script asked.
function EclRunner:GET_BOSS_INT(register, which, ...)
    -- Three words: where it writes, which fact it asks for, and one more the game keeps. All three
    -- are recorded because the original records all three.
    self:record('GET_BOSS_INT', register, which, ...)
    self:registerTable(register)[register] = 0
end


-- Instructions that only report what they were given. They are part of the script's meaning -- a
-- boss's interrupt, a callback, a laser's angle -- but none of them changes what the script does
-- next, so recording them is all the runner has to do.
local reporting = {
    'SET_BOSS_RUN_INTERRUPT', 'SET_PERIODIC_CALLBACK', 'ADD_LASER_ANGLE', 'SET_LASER_POS_REL',
    'SET_LASER_HIDE_WARNING', 'SET_LASER_ANGLE', 'FREEZE_ECL_DURING_BOMB',
    'SET_IS_SURVIVAL_SPELLCARD', 'SET_SCRIPT_WAIT_TIME', 'SET_LASER_OFFSETS',
    'SET_LASER_START_LEN', 'SET_GRAZE_SIZE', 'REMOVE_BULLETS_RADIUS',
    'REMOVE_ALL_BULLETS_NO_ITEMS', 'SET_AXIS_SPEED', 'SET_SPECIAL_EFFECT_POS',
    'SET_PRIMARY_VM_ROT_Z', 'SET_LASER_IDX',
}

for _, name in ipairs(reporting) do
    EclRunner[name] = function(self, ...)
        self:record(name, ...)
    end
end

-- A linear interpolation between two values, written to a register.
function EclRunner:LERP(register, start, finish, t)
    self:record('LERP', register, start, finish, t)
start = self:derefFloat(start)
    finish = self:derefFloat(finish)
    t = self:derefFloat(t)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = start + (finish - start) * t

end

-- A velocity from an angle and a magnitude: the two components, written to two registers.
function EclRunner:VEC_FROM_ANGLE_MAG(xRegister, yRegister, angle, magnitude)
    self:record('VEC_FROM_ANGLE_MAG', xRegister, yRegister, angle, magnitude)
angle = self:derefFloat(angle)
    magnitude = self:derefFloat(magnitude)
    self.floatTable(xRegister)[xRegister] = math.cos(angle) * magnitude
    self.floatTable(yRegister)[yRegister] = math.sin(angle) * magnitude

end

-- The angle of a vector, in the range the game keeps angles in.
function EclRunner:ATAN2(register, y, x)
    self:record('ATAN2', register, y, x)
y = self:derefFloat(y)
    x = self:derefFloat(x)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = math.atan(y, x)

end

-- A signed decrement.
function EclRunner:DEC(register, amount)
    self:record('DEC', register, amount)
amount = self:derefInt(amount)
    self:registerTable(register)[register] = self:intRegister(register) - amount

end

-- The angle for an enemy to leave along, drawn from the generator.
function EclRunner:RAND_EXIT_ANGLE(register)
    local half = math.pi / 2.0
    local value
    if self.playerPos.x < 192.0 then
        value = self:randomFloat() * half + 3 * math.pi / 4
    else
        value = self:randomFloat() * half - math.pi / 4
    end
    local twoPi = 2 * math.pi
    value = value - twoPi * math.floor((value + math.pi) / twoPi)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = value
    self:record('RAND_EXIT_ANGLE', register)
end

-- A value the game holds about a boss. The runner answers zero, as it does for the integer one.
function EclRunner:GET_BOSS_FLOAT(register, which, ...)
    -- Three words, as the file holds: where it writes, which fact it asks for, and one more. The
    -- game reads a boss's field; here it answers zero.
    self:record('GET_BOSS_FLOAT', register, which, ...)
    local key = asFloatRegister(register)
    self:floatTable(key)[key] = 0.0
end


-- The instructions no recorded stage reached.
--
-- Each was written from the interpreter's own handling rather than from a trace, so none of them is
-- checked against the game. They are here so that a script which names one does not stop: reaching
-- one is the edge of what the comparison can check, and a fault in one would be found by a trace
-- that reached it rather than by this.

local reportingLate = {
    'AIM_LASER_ANGLE_AT_PLAYER', 'CLEAR_LASERS', 'IDFK', 'SET_NO_STACK_RET',
    'SET_RUN_INTERRUPT', 'SET_VM_INTERRUPT', 'TEST_LASER_NOT_IN_USE',
    'SPAWN_LASER_PATTERN_MOVING', 'SPAWN_PREV_BULLET_PATTERN',
    'SPAWN_BULLET_PATTERN_ANGLE_RANDOM', 'SPAWN_BULLET_PATTERN_RING_SHIFTED_AIMED',
    'SPAWN_BULLET_PATTERN_RING_SPEED_RANDOM', 'MOVE_AT_PLAYER',
}

for _, name in ipairs(reportingLate) do
    EclRunner[name] = function(self, ...)
        self:record(name, ...)
    end
end

-- Adds to a register held as a time: the interval timers the move instructions use.
function EclRunner:ADD_TIME(register, amount)
    self:record('ADD_TIME', register, amount)
amount = self:derefInt(amount)
    self:registerTable(register)[register] = self:intRegister(register) + amount

end

function EclRunner:MOD_FLOAT(register, left, right)
    self:record('MOD_FLOAT', register, left, right)
left = self:derefFloat(left)
    right = self:derefFloat(right)
    local result = right == 0.0 and 0.0 or (left % right)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = result

end

-- A float in a range: the generator's fraction scaled from one bound to another.
function EclRunner:RAND_FLOAT_RANGE(register, low, high)
    self:record('RAND_FLOAT_RANGE', register, low, high)
low = self:derefFloat(low)
    high = self:derefFloat(high)
    self:floatTable(asFloatRegister(register))[asFloatRegister(register)] = low + (high - low) * self:randomFloat()

end

-- The move interpolators. The timer decides how long the movement takes; the interpreter stores it
-- and the frame reads it, so nothing here changes what the script does next.
function EclRunner:SET_MOVE_INTERP_TIMER_INTERP(...)
    self:record('SET_MOVE_INTERP_TIMER_INTERP', ...)
end

function EclRunner:SET_MOVE_INTERP_TIMER_RADIAL(...)
    self:record('SET_MOVE_INTERP_TIMER_RADIAL', ...)
end

function EclRunner:SET_ORBIT_ANGLE(...)
    self:record('SET_ORBIT_ANGLE', ...)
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
function EclRunner:run(script, steps, maxJumps, allSubs, difficulty, startSub, seed)
    maxJumps = maxJumps or 10000
    self.finished = false
    self.clock = 0
    self.startSub = startSub or 0
    self.initialSeed = seed or 0
    self.intRegisters = {}
    self.floatRegisters = {}
    self.localInts = {}
    self.localFloats = {}
    self.log = {}
    self.subs = allSubs or {}
    self.callDepth = 0
    self.currentSub = self.startSub or 0
    -- The generator's state: a seed and a count of how many numbers have been drawn from it. The
    -- count is not used by the arithmetic, only reported, so that a sequence that diverged can be
    -- told apart from one that never drew at all.
    self.seed = self.initialSeed or 0
    self.generationCount = 0
    -- Where the player is standing, as far as the script can tell. Only the angle a boss leaves at
    -- depends on it; a comparison that leaves it at the middle of the playfield is comparing
    -- everything except where the player happened to be.
    self.playerPos = self.playerPos or { x = 192.0, y = 384.0 }
    -- The same encoding the game uses: a bit per difficulty, Easy being bit 0.
    self.difficultyMask = 1 << (difficulty or 0)
    -- The same number, kept by name: a script reads it through 10016 and branches on it.
    self.difficulty = difficulty or 0

    local routine = coroutine.create(script)
    local jumps = 0

    -- The call stack, as coroutines.
    --
    -- `SUB_CALL` yields `{ call = n }` and leaves the caller suspended exactly where it is; the
    -- callee becomes the routine being resumed. `SUB_RET` yields `{ ret = true }`, the callee is
    -- dropped and the caller resumes -- which continues it at the instruction after the call, with
    -- the clock it had then, because that is what the suspended coroutine still holds.
    --
    -- That is the same thing the interpreter does with `savedContextStack`, except nothing has to be
    -- copied: a coroutine is already a saved context.
    local stack = {}

    -- Resumes the routine on top of the stack once, and says what it did.
    --
    -- `'wait'` is `at` yielding because the clock is behind: the caller has to see it so the clock
    -- can advance. `'returned'` is a callee that ran off the end of its function without a
    -- `SUB_RET`, which is a return all the same. `'end'` is the top-level script finishing.
    local function settle()
        local current = stack[#stack] or routine
        if coroutine.status(current) == 'dead' then
            if #stack > 0 then
                table.remove(stack)
                return 'returned', nil
            end
            self.finished = true
            return 'end', 0
        end
        local ok, kind, target = coroutine.resume(current, self)
        if not ok then
            error('subroutine failed: ' .. tostring(kind))
        end
        if kind == nil then
            return 'wait', nil
        end
        return kind, target
    end

    -- Settles until the routine on top of the stack has something the clock loop has to act on. A
    -- call or a return changes which routine is on top and is not one of those; a wait is.
    local function next_event()
        while true do
            local kind, target = settle()
            if kind == 'wait' or kind == 'end' or kind == 'jump' then
                return kind, target
            end
            if type(kind) == 'table' and kind.call then
                local callee = self.subs[kind.call]
                if not callee then
                    self.finished = true
                    return 'end', 0
                end
                stack[#stack + 1] = coroutine.create(function()
                    callee(self)
                end)
            elseif type(kind) == 'table' and kind.ret then
                if #stack > 0 then
                    table.remove(stack)
                end
            end
            -- 'returned' and the call/return cases fall through to the next pass.
        end
    end

    local kind, target = next_event()
    local ticks = 0

    while not self.finished and ticks < steps do
        if kind == 'jump' then
            jumps = jumps + 1
            if jumps > maxJumps then
                break
            end
            -- Jumping does not advance time; the subroutine lands somewhere and continues.
            kind, target = next_event()
        else
            -- 'wait' or 'end': the clock advances either way, which is what the interpreter did --
            -- it stopped the frame and moved its clock on.
            self.clock = self.clock + 1
            ticks = ticks + 1
            kind, target = next_event()
        end
    end

    return self.log
end


-- The instructions that only set something on the enemy, or ask the game to make
-- something. Each reports the arguments it was given and nothing else: what the
-- game does with them is the game's, and what is being checked is that the script
-- asks for the same things, in the same order, at the same moments.

-- Adds one to an int register. Used as a loop counter, so it has to actually count: a method that
-- only recorded it left the loop running forever, and a script that tests the counter never saw it
-- change.
function EclRunner:INC(register, ...)
    self:record('INC', register, ...)
    local id = register
    self:registerTable(id)[id] = self:intRegister(id) + 1
end

function EclRunner:SIN(register, source)
    self:record('SIN', register, source)
    local key = asFloatRegister(register)
    self:floatTable(key)[key] = math.sin(self:derefFloat(source))
end

function EclRunner:COS(register, source)
    self:record('COS', register, source)
    local key = asFloatRegister(register)
    self:floatTable(key)[key] = math.cos(self:derefFloat(source))
end

-- A conditional jump.
--
-- The comparison decides whether the jump is taken; the jump moves the cursor. Here it only
-- decides, because the cursor is the coroutine's position and moving it is a `goto` the script was
-- written with. `took_jump` is how the script learns whether to take it.
--
-- The jump happens when the comparison holds -- `JUMP_IF_EQ` jumps when the two are equal -- which
-- is the opposite of what the old `compare` did, where the block ran when the comparison did *not*
-- hold because the block was the code the jump skipped. The block is gone now; there is only the
-- jump.
local function jumpCondition(opcode, test, isFloat)
    return function(self, left, right, ...)
        self:record(opcode, left, right, ...)
        local function value(argument)
            if type(argument) == 'table' then
                if isFloat then
                    -- The word names the register the same way a write does, so it has to be
                    -- converted the same way: 10018 arrives as 0x461c8800, and looking that up
                    -- finds nothing.
                    return self:floatRegister(asFloatRegister(argument.r))
                end
                return self:intRegister(argument.r)
            end
            -- A literal: an integer, or a float's bit pattern when the instruction compares floats.
            -- 192.0 is 0x43400000, and comparing that number against a float is true where the game
            -- says false.
            if isFloat and type(argument) == 'number' and math.type(argument) == 'integer' then
                return wordAsFloat(argument)
            end
            return argument
        end
        local a = value(left)
        local b = value(right)
        if test == '==' then
            self.jumped = a == b
        elseif test == '~=' then
            self.jumped = a ~= b
        elseif test == '<' then
            self.jumped = a < b
        elseif test == '<=' then
            self.jumped = a <= b
        elseif test == '>' then
            self.jumped = a > b
        elseif test == '>=' then
            self.jumped = a >= b
        else
            self.jumped = false
        end
    end
end

EclRunner.JUMP_IF_EQ = jumpCondition('JUMP_IF_EQ', '==', false)
EclRunner.JUMP_IF_NEQ = jumpCondition('JUMP_IF_NEQ', '~=', false)
EclRunner.JUMP_IF_LT = jumpCondition('JUMP_IF_LT', '<', false)
EclRunner.JUMP_IF_LEQ = jumpCondition('JUMP_IF_LEQ', '<=', false)
EclRunner.JUMP_IF_GT = jumpCondition('JUMP_IF_GT', '>', false)
EclRunner.JUMP_IF_GEQ = jumpCondition('JUMP_IF_GEQ', '>=', false)

EclRunner.JUMP_IF_EQ_FLOAT = jumpCondition('JUMP_IF_EQ_FLOAT', '==', true)
EclRunner.JUMP_IF_NEQ_FLOAT = jumpCondition('JUMP_IF_NEQ_FLOAT', '~=', true)
EclRunner.JUMP_IF_LT_FLOAT = jumpCondition('JUMP_IF_LT_FLOAT', '<', true)
EclRunner.JUMP_IF_LEQ_FLOAT = jumpCondition('JUMP_IF_LEQ_FLOAT', '<=', true)
EclRunner.JUMP_IF_GT_FLOAT = jumpCondition('JUMP_IF_GT_FLOAT', '>', true)
EclRunner.JUMP_IF_GEQ_FLOAT = jumpCondition('JUMP_IF_GEQ_FLOAT', '>=', true)

-- What the last conditional decided, for the script to act on.
function EclRunner:took_jump()
    return self.jumped == true
end

function EclRunner:SET_WAIT_TIMER(...)
    self:record('SET_WAIT_TIMER', ...)
end

function EclRunner:SET_POS(...)
    self:record('SET_POS', ...)
end

function EclRunner:SET_ANGULAR_VEL(...)
    self:record('SET_ANGULAR_VEL', ...)
end

function EclRunner:SET_MOVE_SPEED(...)
    self:record('SET_MOVE_SPEED', ...)
end

function EclRunner:SET_MOVE_ACCEL(...)
    self:record('SET_MOVE_ACCEL', ...)
end

function EclRunner:MOVE_POS_TIME(...)
    self:record('MOVE_POS_TIME', ...)
end

function EclRunner:MOVE_ORBIT(...)
    self:record('MOVE_ORBIT', ...)
end

function EclRunner:SET_ORBIT_RADIUS(...)
    self:record('SET_ORBIT_RADIUS', ...)
end

function EclRunner:SET_MOVEMENT_BOUNDS(...)
    self:record('SET_MOVEMENT_BOUNDS', ...)
end

function EclRunner:DISABLE_MOVEMENT_BOUNDS(...)
    self:record('DISABLE_MOVEMENT_BOUNDS', ...)
end

function EclRunner:SPAWN_BULLET_PATTERN_SPREAD_ABS(...)
    self:record('SPAWN_BULLET_PATTERN_SPREAD_ABS', ...)
end

function EclRunner:SPAWN_BULLET_PATTERN_RING_AIMED(...)
    self:record('SPAWN_BULLET_PATTERN_RING_AIMED', ...)
end

function EclRunner:SPAWN_BULLET_PATTERN_RING_ABS(...)
    self:record('SPAWN_BULLET_PATTERN_RING_ABS', ...)
end

function EclRunner:SPAWN_BULLET_PATTERN_RING_SHIFTED_ABS(...)
    self:record('SPAWN_BULLET_PATTERN_RING_SHIFTED_ABS', ...)
end

function EclRunner:SPAWN_BULLET_PATTERN_RANDOM(...)
    self:record('SPAWN_BULLET_PATTERN_RANDOM', ...)
end

function EclRunner:SET_SHOOT_INTERVAL(...)
    self:record('SET_SHOOT_INTERVAL', ...)
end

function EclRunner:SET_SHOOT_INTERVAL_RAND(...)
    self:record('SET_SHOOT_INTERVAL_RAND', ...)
end

function EclRunner:DISABLE_BULLETS(...)
    self:record('DISABLE_BULLETS', ...)
end

function EclRunner:ENABLE_BULLETS(...)
    self:record('ENABLE_BULLETS', ...)
end

function EclRunner:SET_SHOOT_OFFSET(...)
    self:record('SET_SHOOT_OFFSET', ...)
end

function EclRunner:INIT_BULLET_CMD(...)
    self:record('INIT_BULLET_CMD', ...)
end

function EclRunner:REMOVE_ALL_BULLETS_SPAWN_ITEMS(...)
    self:record('REMOVE_ALL_BULLETS_SPAWN_ITEMS', ...)
end

function EclRunner:SET_BULLET_SOUND(...)
    self:record('SET_BULLET_SOUND', ...)
end

function EclRunner:BEGIN_SPELLCARD(...)
    self:record('BEGIN_SPELLCARD', ...)
end

function EclRunner:END_SPELLCARD(...)
    self:record('END_SPELLCARD', ...)
end

function EclRunner:SPAWN_ENEMY_REL(...)
    self:record('SPAWN_ENEMY_REL', ...)
end

function EclRunner:REMOVE_ALL_ENEMIES(...)
    self:record('REMOVE_ALL_ENEMIES', ...)
end

function EclRunner:SET_SUB_ANM(...)
    self:record('SET_SUB_ANM', ...)
end

function EclRunner:SET_BOSS(...)
    self:record('SET_BOSS', ...)
end

function EclRunner:SPAWN_EFFECT(...)
    self:record('SPAWN_EFFECT', ...)
end

function EclRunner:SET_HAS_CONTACT_HITBOX(...)
    self:record('SET_HAS_CONTACT_HITBOX', ...)
end

function EclRunner:SET_CAN_BE_DAMAGED(...)
    self:record('SET_CAN_BE_DAMAGED', ...)
end

function EclRunner:SET_IS_HITTABLE(...)
    self:record('SET_IS_HITTABLE', ...)
end

function EclRunner:PLAY_SOUND(...)
    self:record('PLAY_SOUND', ...)
end

function EclRunner:SET_DEATH_TYPE(...)
    self:record('SET_DEATH_TYPE', ...)
end

function EclRunner:SET_DEATH_CALLBACK_SUB(...)
    self:record('SET_DEATH_CALLBACK_SUB', ...)
end

function EclRunner:SET_INTERRUPT(...)
    self:record('SET_INTERRUPT', ...)
end

function EclRunner:SET_LIFE(...)
    self:record('SET_LIFE', ...)
end

function EclRunner:SET_TIMER(...)
    self:record('SET_TIMER', ...)
end

function EclRunner:SET_LIFE_CALLBACK_THRESHOLD(...)
    self:record('SET_LIFE_CALLBACK_THRESHOLD', ...)
end

function EclRunner:SET_LIFE_CALLBACK_SUB(...)
    self:record('SET_LIFE_CALLBACK_SUB', ...)
end

function EclRunner:SET_TIMER_CALLBACK_THRESHOLD(...)
    self:record('SET_TIMER_CALLBACK_THRESHOLD', ...)
end

function EclRunner:SET_TIMER_CALLBACK_SUB(...)
    self:record('SET_TIMER_CALLBACK_SUB', ...)
end

function EclRunner:SPAWN_ITEMS(...)
    self:record('SPAWN_ITEMS', ...)
end

function EclRunner:SET_VM_AUTO_ROTATE(...)
    self:record('SET_VM_AUTO_ROTATE', ...)
end

function EclRunner:SET_NUM_BOSS_LIFE_MARKERS(...)
    self:record('SET_NUM_BOSS_LIFE_MARKERS', ...)
end

function EclRunner:SET_PRIMARY_VM_INTERRUPT(...)
    self:record('SET_PRIMARY_VM_INTERRUPT', ...)
end

function EclRunner:BIND_TIMER_CALLBACK_TO_DEATH(...)
    self:record('BIND_TIMER_CALLBACK_TO_DEATH', ...)
end

function EclRunner:SET_IS_PROJECTILE(...)
    self:record('SET_IS_PROJECTILE', ...)
end

function EclRunner:SET_TRAIL(...)
    self:record('SET_TRAIL', ...)
end

function EclRunner:SET_BOSS_HEALTH(...)
    self:record('SET_BOSS_HEALTH', ...)
end

function EclRunner:SET_INVINCIBILITY_TIMER(...)
    self:record('SET_INVINCIBILITY_TIMER', ...)
end

function EclRunner:SET_LIFE_CALLBACK(...)
    self:record('SET_LIFE_CALLBACK', ...)
end

function EclRunner:SPAWN_POINT_ITEMS(...)
    self:record('SPAWN_POINT_ITEMS', ...)
end

function EclRunner:ADD_CHERRY_PLUS(...)
    self:record('ADD_CHERRY_PLUS', ...)
end

return EclRunner
