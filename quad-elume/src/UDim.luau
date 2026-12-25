export type UDim = {
    read Scale: number,
    read Offset: number,
}

const meta = {
    __eq = function(a: UDim, b: UDim): boolean
        return a.Scale == b.Scale and a.Offset == b.Offset
    end,
    __tostring = function(self: UDim): string
        return `{self.Scale}, {self.Offset}`
    end,
}

const UDim = {}

function UDim.new(scale: number?, offset: number?): UDim
    return table.freeze(setmetatable({ Scale = scale or 0, Offset = offset or 0 }, meta)) :: any
end

return table.freeze(UDim)
