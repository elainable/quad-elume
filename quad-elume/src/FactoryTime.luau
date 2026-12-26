const task = require("@elume/task")

const QuadTypes = require("../luau_packages/quad_types")

return function(quad: QuadTypes.Quad)
    -- quad's order is (func, delay); task.delay takes (seconds, func)
    function quad.Backend.setTimeout(func: () -> (), delay: number): QuadTypes.Timeout
        if type(func) ~= "function" then
            error(`quad-elume: setTimeout: func must be a function (got {typeof(func)})`, 2)
        end
        if type(delay) ~= "number" or delay ~= delay or delay < 0 then
            error(`quad-elume: setTimeout: delay must be a non-negative number (got {tostring(delay)})`, 2)
        end

        return { __quadTimeout = true :: true, _native = task.delay(delay, func :: any) }
    end

    -- Cancelling a timeout that already fired does nothing (task.cancel closes a dead thread quietly)
    function quad.Backend.clearTimeout(timeout: QuadTypes.Timeout)
        if type(timeout) ~= "table" or timeout.__quadTimeout ~= true then
            error(`quad-elume: clearTimeout: timeout must come from setTimeout (got {typeof(timeout)})`, 2)
        end

        task.cancel(timeout._native)
    end
end
