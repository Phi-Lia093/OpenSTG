-- A check of the runner's own machinery, without any ECL in it.
--
-- The runner resumes a coroutine that suspends on `at` and on jumps. Before trusting it against a
-- real subroutine, it is worth knowing whether the resume loop itself works: a plain script that
-- waits twice should report two waits and then finish.
--
-- This is run the same way as a subroutine, through test/test_ecl_vm.py's driver.

local EclRunner = dofile('test/vm/ecl_runner.lua')
local runner = EclRunner.new()

local script = function(e)
    e:record('BEFORE')
    e:at(2)
    e:record('AT_TWO')
    e:at(4)
    e:record('AT_FOUR')
    e:END()
end

local ok, result = pcall(function()
    return runner:run(script, 10, 100)
end)

print('ok: ' .. tostring(ok))
if not ok then
    print('error: ' .. tostring(result))
else
    print('log entries: ' .. tostring(#result))
    for _, line in ipairs(result) do
        print('  ' .. line)
    end
end
