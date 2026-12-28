export type UDim = {
    read Scale: number,
    read Offset: number,
    Lerp: (self: UDim, goal: UDim, alpha: number) -> UDim,
}

const methods = {}

const meta = {
    __eq = function(a: UDim, b: UDim): boolean
        return a.Scale == b.Scale and a.Offset == b.Offset
    end,
    __tostring = function(self: UDim): string
        return `{self.Scale}, {self.Offset}`
    end,
    __index = methods,
}

const UDim = {}

function UDim.new(scale: number?, offset: number?): UDim
    return table.freeze(setmetatable({ Scale = scale or 0, Offset = offset or 0 }, meta)) :: any
end

-- The value part of the way to goal, 0 is self and 1 is goal
function methods.Lerp(self: UDim, goal: UDim, alpha: number): UDim
    return UDim.new(self.Scale + (goal.Scale - self.Scale) * alpha, self.Offset + (goal.Offset - self.Offset) * alpha)
end

return table.freeze(UDim)
