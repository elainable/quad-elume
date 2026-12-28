const UDim = require("./UDim")

export type UDim2 = {
    read X: UDim.UDim,
    read Y: UDim.UDim,
    Lerp: (self: UDim2, goal: UDim2, alpha: number) -> UDim2,
}

const methods = {}

const meta = {
    __eq = function(a: UDim2, b: UDim2): boolean
        return a.X == b.X and a.Y == b.Y
    end,
    __tostring = function(self: UDim2): string
        return `\{{self.X}}, \{{self.Y}}`
    end,
    __index = methods,
}

const UDim2 = {}

function UDim2.new(xScale: number?, xOffset: number?, yScale: number?, yOffset: number?): UDim2
    return table.freeze(setmetatable({ X = UDim.new(xScale, xOffset), Y = UDim.new(yScale, yOffset) }, meta)) :: any
end

function UDim2.fromScale(x: number?, y: number?): UDim2
    return UDim2.new(x, 0, y, 0)
end

function UDim2.fromOffset(x: number?, y: number?): UDim2
    return UDim2.new(0, x, 0, y)
end

-- The value part of the way to goal, 0 is self and 1 is goal
function methods.Lerp(self: UDim2, goal: UDim2, alpha: number): UDim2
    return table.freeze(setmetatable({ X = self.X:Lerp(goal.X, alpha), Y = self.Y:Lerp(goal.Y, alpha) }, meta)) :: any
end

return table.freeze(UDim2)
