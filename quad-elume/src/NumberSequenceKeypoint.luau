export type NumberSequenceKeypoint = {
    -- 0 to 1 along the sequence
    read Time: number,
    read Value: number,
    -- kept for Roblox code; quad-elume draws Value only
    read Envelope: number,
}

const meta = {
    __eq = function(a: NumberSequenceKeypoint, b: NumberSequenceKeypoint): boolean
        return a.Time == b.Time and a.Value == b.Value and a.Envelope == b.Envelope
    end,
    __tostring = function(self: NumberSequenceKeypoint): string
        return `{self.Time} {self.Value} {self.Envelope}`
    end,
}

const NumberSequenceKeypoint = {}

function NumberSequenceKeypoint.new(time: number, value: number, envelope: number?): NumberSequenceKeypoint
    return table.freeze(setmetatable({ Time = time, Value = value, Envelope = envelope or 0 }, meta)) :: any
end

return table.freeze(NumberSequenceKeypoint)
