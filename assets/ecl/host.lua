-- What the enemy scripts run on, when they run inside the game.
--
-- A script in assets/ecl/ is a call per instruction. Each call names an instruction and its
-- arguments; this hands it to the game, which performs it with its own implementation -- the switch
-- in EclManager, which already knows what every opcode means against the live managers. Writing that
-- meaning again here would have been a second copy of 159 cases, and every one would have had to be
-- right before anything worked.
--
-- So the Lua side owns the control flow -- which instruction comes next, when the clock has reached
-- it, whether a jump is taken -- and the game owns what an instruction does.
--
-- `at(t)` is where the two meet. A script written this way is a loop with waits in it, and a wait is
-- the one place it has to give the game a turn: while the enemy's clock is behind the time asked
-- for, `at` yields, and the game resumes it on a later frame when the clock has caught up. That is
-- the same decision the binary interpreter made by comparing an instruction's time with the clock,
-- expressed as a coroutine instead of a cursor.

local E = {}
local state = nil

-- The clock is the game's, not a copy.
--
-- A script waits for the clock to reach a time, and the game advances it one frame at a time. If
-- the script kept its own number the two would drift apart the moment anything else touched the
-- enemy's timer -- an interrupt, a callback, a wait timer -- and the script would run instructions
-- the interpreter would not have. So reading and writing the clock go through the host, which is
-- looking at the enemy's own.
-- The clock is the game's, not a copy.
--
-- A script waits for the clock to reach a time, and the game advances it one frame at a time. If
-- the script kept its own number the two would drift apart the moment anything else touched the
-- enemy's timer -- an interrupt, a callback, a wait timer -- and the script would run instructions
-- the interpreter would not have.
local function clock()
    return ecl_clock()
end

-- Waits for the clock to reach `t`, then gives the game a turn.
--
-- The turn is the part that matters. A script is a loop with waits in it, and a wait that returns
-- as soon as the clock has arrived lets the loop run again -- and again -- within one frame, until
-- it reaches a time the game has not advanced to. That is not what the interpreter did: it ran the
-- instructions belonging to one time and then stopped for the frame, whether or not more were due.
--
-- So `at` always yields, once, after the instructions of this time have run. The next frame resumes
-- it, and it waits again at the next `at` if the clock has not caught up.
function E:at(t)
    while clock() < t do
        coroutine.yield()
    end
    coroutine.yield()
end

-- Set the clock outright, without waiting. A loop that jumps backwards does this: the jump sets the
-- clock, and every pass starts from it.
function E:setClock(t)
    ecl_set_clock(t)
end

-- A point where the script gives the game a turn even when the clock has not reached anything. Used
-- by the loops that never end, so that one call does not run the whole stage.
function E:tick()
    coroutine.yield()
end

-- A guard the generated scripts use around an instruction only some difficulties reach. The game's
-- own skip test still runs, so this only has to exist.
function E:only(mask)
    return self
end

-- A conditional jump.
--
-- The scripts were written for a comparison that answers whether the block runs, and that is what
-- this answers: the block runs when the comparison does not hold, because the jump happens when it
-- does. The values come from the game, so that a register read is of the enemy the game is running
-- and not of a copy.
function E:compare(left, test, right, name, isFloat, ...)
    local function value(v)
        if type(v) ~= 'table' then
            return v
        end
        return ecl_value(v.r, isFloat and true or false)
    end

    local a = value(left)
    local b = value(right)

    if test == '==' then return a == b end
    if test == '~=' then return a ~= b end
    if test == '<' then return a < b end
    if test == '<=' then return a <= b end
    if test == '>' then return a > b end
    if test == '>=' then return a >= b end
    return false
end

-- The jump a loop makes once per pass. The loop itself is the jump; this only has to not fail.
function E:jumped(name, time, ...)
end

-- Reading and writing a register from Lua.
--
-- The generated scripts use these in their loops: a counted loop reads its counter, and a
-- decrementing one writes it back. They are not instructions -- the binary did the same work in the
-- loop condition of a `DEC_JUMP` -- so they go to the game directly rather than through the
-- instruction path, which has nothing by these names.
function E:intRegister(id)
    return ecl_read(id, false)
end

function E:setIntRegister(id, value)
    ecl_write(id, value, false)
end

function E:floatRegister(id)
    return ecl_read(id, true)
end

function E:setFloatRegister(id, value)
    ecl_write(id, value, true)
end

-- The instruction name a method stands for. Kept as a table so that a name the scripts use but the
-- host has no method for is reported rather than silently turned into a call of nothing.
setmetatable(E, {
    __index = function(self, name)
        return function(...)
            -- The end of a script is not an instruction: opcode -1 is the terminator, not something
            -- the interpreter dispatches, so there is nothing to hand to the game. The script stops
            -- here, which the host reads as the script having finished.
            if name == 'END' then
                coroutine.yield('end')
                return
            end
            ecl_instruction(name, ...)
        end
    end,
})

-- Starts a script as a coroutine.
--
-- `script` is a subroutine from the stage's table; `start` is the table the host keeps for it, whose
-- only field that matters is the clock. What comes back is the coroutine, which the host resumes
-- once per frame.
return function(script)
    return coroutine.create(function()
        script(E)
    end)
end
