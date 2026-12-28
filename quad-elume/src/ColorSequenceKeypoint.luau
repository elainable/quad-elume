const Color3 = require("./Color3")

export type ColorSequenceKeypoint = {
    -- 0 to 1 along the sequence
    read Time: number,
    read Value: Color3.Color3,
}

const meta = {
    __eq = function(a: ColorSequenceKeypoint, b: ColorSequenceKeypoint): boolean
        return a.Time == b.Time and a.Value == b.Value
    end,
    __tostring = function(self: ColorSequenceKeypoint): string
        return `{self.Time} {self.Value}`
    end,
}

const ColorSequenceKeypoint = {}

function ColorSequenceKeypoint.new(time: number, color: Color3.Color3): ColorSequenceKeypoint
    return table.freeze(setmetatable({ Time = time, Value = color }, meta)) :: any
end

return table.freeze(ColorSequenceKeypoint)
