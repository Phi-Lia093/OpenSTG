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
    if type(callee) ~= 'function' then
        return
    end

    -- Reported as an instruction, because the interpreter reports one. It is not sent to the game --
    -- the call is the script's own -- but the comparison is between the two instruction sequences,
    -- and a call missing from one of them shifts everything after it.
    ecl_note('SUB_CALL', subId)
    ecl_enter_sub(subId)
    callee(self)
    ecl_leave_sub()
end

function E:SUB_RET()
    -- The callee's function ends here. `SUB_CALL` puts the caller's clock and locals back.
    --
    -- Reported for the same reason as the call: the interpreter records both, and a return that is
    -- missing from one sequence is a difference that is not there.
    ecl_note('SUB_RET')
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
    -- A call and a return are the script's own control flow, with or without a difficulty mask, and
    -- they must not be handed to the game: its switch does nothing for them on the script path, so
    -- the call would be dropped without a word.
    --
    -- The mask still decides whether the call happens. `sub 42` calls four attack patterns in a row,
    -- each carrying one difficulty's bit, and only the one that belongs to the difficulty being
    -- played runs -- which is why a Normal run showed a mixture of Normal and Lunatic bullets when
    -- this test was left out.
    if name == 'SUB_CALL' or name == 'SUB_RET' then
        if (mask & ecl_difficulty_mask()) == 0 then
            return
        end
        if name == 'SUB_CALL' then
            return E.SUB_CALL(self, ...)
        end
        return E.SUB_RET(self, ...)
    end
    ecl_instruction(name, mask, ...)
end

-- Everything else is an instruction, by name, with the arguments the binary holds.
--
-- `END` is not an instruction: opcode -1 is the terminator, not something the interpreter
-- dispatches, and there is nothing for the game to perform. The script stops here, which the C side
-- reads as the subroutine having finished.
setmetatable(E, {
    __index = function(self, name)
        -- The object is the first argument of a method call and is dropped here, so that the stack
        -- this reaches the game with is the name, the mask, and the arguments -- the same shape
        -- `op` passes. Having the two routes differ by one shifted every argument of every
        -- instruction that goes through `op`, which is most of what sets an enemy up.
        return function(_, ...)
            if name == 'END' then
                -- The end of a script is the end of the function, not a failure.
                --
                -- It used to raise an error so that the C side would learn the script had finished.
                -- A callee reached through `SUB_CALL` runs inside the caller's coroutine, though, so
                -- that error travelled up into the caller and ended it too -- which killed the
                -- mid-stage boss the moment its first attack pattern finished. Returning ends the
                -- function that is ending, and leaves the caller exactly where it was.
                return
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
