const task: any = require("@elume/task")
const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

-- a fake scheduler: delay only records, run() fires everything due
const pending = {}
task.delay = function(seconds, f)
    const thread = coroutine.create(f)
    table.insert(pending, { seconds = seconds, thread = thread })
    return thread
end
task.cancel = function(thread)
    for i, entry in pending do
        if entry.thread == thread then
            table.remove(pending, i)
        end
    end
end
const function run()
    for _, entry in table.clone(pending) do
        coroutine.resume(entry.thread)
    end
    table.clear(pending)
end

do
    local fired = 0
    const timeout = quad.Backend.setTimeout(function()
        fired += 1
    end, 0.5)

    assert(timeout.__quadTimeout == true)
    assert(pending[1].seconds == 0.5, "delay goes first to task.delay")

    run()
    assert(fired == 1)

    -- a timeout that already fired cancels quietly
    quad.Backend.clearTimeout(timeout)
end

do
    local fired = false
    const timeout = quad.Backend.setTimeout(function()
        fired = true
    end, 1)
    quad.Backend.clearTimeout(timeout)
    run()
    assert(not fired)
end

assert(not pcall(quad.Backend.setTimeout, function() end, -1))
assert(not pcall(quad.Backend.setTimeout, "nope", 1))
assert(not pcall(quad.Backend.clearTimeout, {}))

-- q.Debounce runs on these two ops
do
    const source = quad.Source(0)
    const settled = source:Apply(quad.Debounce { Time = 0.2 })
    const seen = {}
    const observer = settled:Observer(function(state)
        table.insert(seen, state:Get())
    end)
    quad.Backend.bindLifetime(quad.Elem "Frame" {}, observer)
    table.clear(seen)

    source:Set(1)
    source:Set(2)
    assert(#seen == 0, "nothing before the window closes")

    run()
    assert(#seen == 1 and seen[1] == 2, table.concat(seen, ","))
end
