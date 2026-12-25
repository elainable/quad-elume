export type Color3 = {
    read R: number,
    read G: number,
    read B: number,
}

const meta = {
    __eq = function(a: Color3, b: Color3): boolean
        return a.R == b.R and a.G == b.G and a.B == b.B
    end,
    __tostring = function(self: Color3): string
        return `{self.R}, {self.G}, {self.B}`
    end,
}

const Color3 = {}

function Color3.new(r: number?, g: number?, b: number?): Color3
    return table.freeze(setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, meta)) :: any
end

function Color3.fromRGB(r: number?, g: number?, b: number?): Color3
    return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

return table.freeze(Color3)
