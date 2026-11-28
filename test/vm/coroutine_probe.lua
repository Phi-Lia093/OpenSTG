-- A check that a coroutine can be resumed from a plain function, and that a method called on a
-- table shared with the coroutine can yield. The runner depends on both; if this fails the runner
-- cannot work and the fault is in the environment rather than in the ECL logic.

local object = { clock = 0 }

function object:at(t)
    while self.clock < t do
        coroutine.yield()
    end
end

function run(script)
    local routine = coroutine.create(script)
    print('status before resume:', coroutine.status(routine))
    local ok, kind = coroutine.resume(routine, object)
    print('resume returned ok='..tostring(ok)..' kind='..tostring(kind))
    print('status after resume:', coroutine.status(routine))
end

run(function(e)
    print('inside coroutine, ismain='..tostring(coroutine.isyieldable()))
    e:at(5)
    print('past at(5), clock='..tostring(e.clock))
end)

print('finished')
