-- What the enemy scripts run on.
--
-- A script is a transcription of the binary: one call per instruction, `goto` for a jump, a label
-- named after the offset a jump targets. Nothing here decides anything -- the object below forwards
-- each instruction to the game, which is where an instruction's meaning lives, and the two things the
-- script does decide with are `at` and `took_jump`.
--
-- `at(t)` waits: it yields inside the game's coroutine, and the game resumes it once per frame. What
-- makes the wait a wait rather than a single frame is the C side -- it yields with a continuation, so
-- the resume comes back *into* the wait. A plain yield would return from it and the script would
-- carry on past.

local E = {}

-- Waits until the enemy's clock has reached `t`. The argument is passed through to the C function,
-- which is what decides whether the wait is over.
function E:at(t)
    return ecl_at(t)
end

-- The clock the script waits on, for the loader to inspect. No script calls it; a reader comparing a
-- script with the binary may.
function E:clock()
    return ecl_clock()
end

-- Sets the clock outright, without waiting: the clock half of a jump.
function E:setClock(t)
    ecl_set_clock(t)
end

-- Whether the last conditional jump was taken.
--
-- A conditional in the binary decides whether the jump happens; here the instruction asks the game
-- and this reports the answer, and the script takes the `goto` the instruction guards.
function E:took_jump()
    return ecl_took_jump()
end

-- Everything else is an instruction, by name, with the arguments the binary holds.
setmetatable(E, {
    __index = function(self, name)
        return function(...)
            ecl_instruction(name, ...)
        end
    end,
})

-- Starts a subroutine as a coroutine. The game resumes it once per frame; `at` is where it gives way.
return function(script)
    return coroutine.create(function()
        script(E)
    end)
end
