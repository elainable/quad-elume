export type Vector2 = {
    read X: number,
    read Y: number,
    Lerp: (self: Vector2, goal: Vector2, alpha: number) -> Vector2,
}

const methods = {}

const meta = {
    __eq = function(a: Vector2, b: Vector2): boolean
        return a.X == b.X and a.Y == b.Y
    end,
    __tostring = function(self: Vector2): string
        return `{self.X}, {self.Y}`
    end,
    __index = methods,
}

const Vector2 = {}

function Vector2.new(x: number?, y: number?): Vector2
    return table.freeze(setmetatable({ X = x or 0, Y = y or 0 }, meta)) :: any
end

-- The value part of the way to goal, 0 is self and 1 is goal
function methods.Lerp(self: Vector2, goal: Vector2, alpha: number): Vector2
    return Vector2.new(self.X + (goal.X - self.X) * alpha, self.Y + (goal.Y - self.Y) * alpha)
end

Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)

return table.freeze(Vector2)
