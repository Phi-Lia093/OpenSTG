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

-- A call, and a return.
--
-- The binary saves the caller's whole context and starts the callee with a clock of zero; a return
-- puts that context back. A coroutine per call is exactly that, and needs nothing copied: the
-- caller's position and clock are already held by the suspended coroutine.
--
-- These are not sent to the game. The game's switch would move a cursor kept in a context the script
-- does not use, and keep a stack of its own that the script never unwinds -- two bookkeepers for one
-- stack. The script nests, and the game is told nothing.
function E:SUB_CALL(subId)
    -- A callee runs inside the caller's coroutine as an ordinary Lua call. That is what makes the
    -- stack work without a second one: the callee's `at` yields straight out to the game, and when
    -- it is resumed it comes back into the callee, which finishes and returns to the line after the
    -- call. The binary's saved context is the C stack here.
    --
    -- Two things have to change and change back: the clock, because a callee's instruction times are
    -- measured from its own start, and the locals, because a callee has its own. Both are put back
    -- on return, which is what makes the caller carry on at the clock it had.
    local callee = ecl_subroutine(subId)
    if not callee then
        return
    end

    ecl_enter_sub(subId)
    callee(self)
    ecl_leave_sub()
end

function E:SUB_RET()
    -- The callee's function ends here. `SUB_CALL` puts the caller's clock and locals back.
end

-- An instruction whose difficulty mask is not "every difficulty".
--
-- The mask says which difficulties the instruction runs on, as a bit each. The interpreter skips an
-- instruction that has no bit for the difficulty being played, so a Lunatic-only instruction must not
-- run on Normal -- and it will, silently, if the mask is not carried across, looking exactly like a
-- script that fires too many bullets because it does.
--
-- The mask cannot be part of the method's name, because a name with a bar in it is not Lua, so it
-- comes as `op`'s first argument instead.
function E:op(mask, name, ...)
    ecl_instruction(name, mask, ...)
end

-- Everything else is an instruction, by name, with the arguments the binary holds.
--
-- `END` is not an instruction: opcode -1 is the terminator, not something the interpreter
-- dispatches, and there is nothing for the game to perform. The script stops here, which the C side
-- reads as the subroutine having finished.
setmetatable(E, {
    __index = function(self, name)
        return function(...)
            if name == 'END' then
                error('script ended', 0)
            end
            ecl_instruction(name, 255, ...)
        end
    end,
})

-- Starts a subroutine as a coroutine. The game resumes it once per frame; `at` is where it gives way.
return function(script)
    return coroutine.create(function()
        script(E)
    end)
end
