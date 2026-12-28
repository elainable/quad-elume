export type Color3 = {
    read R: number,
    read G: number,
    read B: number,
    Lerp: (self: Color3, goal: Color3, alpha: number) -> Color3,
}

const methods = {}

const meta = {
    __eq = function(a: Color3, b: Color3): boolean
        return a.R == b.R and a.G == b.G and a.B == b.B
    end,
    __tostring = function(self: Color3): string
        return `{self.R}, {self.G}, {self.B}`
    end,
    __index = methods,
}

const Color3 = {}

function Color3.new(r: number?, g: number?, b: number?): Color3
    return table.freeze(setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, meta)) :: any
end

function Color3.fromRGB(r: number?, g: number?, b: number?): Color3
    return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

-- The color part of the way to goal, 0 is self and 1 is goal
function methods.Lerp(self: Color3, goal: Color3, alpha: number): Color3
    return Color3.new(
        self.R + (goal.R - self.R) * alpha,
        self.G + (goal.G - self.G) * alpha,
        self.B + (goal.B - self.B) * alpha
    )
end

return table.freeze(Color3)
