export type Style = "Linear" | "Sine" | "Quad" | "Cubic" | "Quart" | "Quint" | "Exponential" | "Circular" | "Back" | "Elastic" | "Bounce"
export type Direction = "In" | "Out" | "InOut"

const function bounceOut(t: number): number
    if t < 1 / 2.75 then
        return 7.5625 * t * t
    elseif t < 2 / 2.75 then
        t -= 1.5 / 2.75
        return 7.5625 * t * t + 0.75
    elseif t < 2.5 / 2.75 then
        t -= 2.25 / 2.75
        return 7.5625 * t * t + 0.9375
    end
    t -= 2.625 / 2.75
    return 7.5625 * t * t + 0.984375
end

-- Every style in its "In" form, the other directions are made from it
const easeIn: { [Style]: (number) -> number } = {
    Linear = function(t)
        return t
    end,
    Sine = function(t)
        return 1 - math.cos(t * math.pi / 2)
    end,
    Quad = function(t)
        return t ^ 2
    end,
    Cubic = function(t)
        return t ^ 3
    end,
    Quart = function(t)
        return t ^ 4
    end,
    Quint = function(t)
        return t ^ 5
    end,
    Exponential = function(t)
        return if t == 0 then 0 else 2 ^ (10 * t - 10)
    end,
    Circular = function(t)
        return 1 - math.sqrt(1 - t * t)
    end,
    Back = function(t)
        return t * t * (2.70158 * t - 1.70158)
    end,
    Elastic = function(t)
        if t == 0 or t == 1 then
            return t
        end
        return -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3)
    end,
    Bounce = function(t)
        return 1 - bounceOut(1 - t)
    end,
}

const TweenEasing = {}

function TweenEasing.has(style: string, direction: string): boolean
    return (easeIn :: any)[style] ~= nil and (direction == "In" or direction == "Out" or direction == "InOut")
end

-- How far along the way the value is when the time is `t` (0 to 1) of the way through
function TweenEasing.ease(style: Style, direction: Direction, t: number): number
    const curve = easeIn[style]
    if direction == "In" then
        return curve(t)
    elseif direction == "Out" then
        return 1 - curve(1 - t)
    end
    return if t < 0.5 then curve(2 * t) / 2 else 1 - curve(2 - 2 * t) / 2
end

return table.freeze(TweenEasing)
