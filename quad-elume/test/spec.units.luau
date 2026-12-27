--[[
	Value types - UDim, UDim2, Vector2 and Color3 work like Roblox's: constructors, equality by value,
	readable tostring. They are module values on `quad.*`, not globals.
]]

const fake = require("./fake")
const quad: any = fake.newQuad()
const UDim, UDim2, Vector2, Color3 = quad.UDim, quad.UDim2, quad.Vector2, quad.Color3

print("=== 1. UDim / UDim2 - 생성자 셋, 값으로 비교 ===")
do
    const size = UDim2.new(0.5, 10, 1, -20)
    assert(size.X.Scale == 0.5 and size.X.Offset == 10, "X")
    assert(size.Y.Scale == 1 and size.Y.Offset == -20, "Y")
    assert(UDim2.fromScale(1, 1) == UDim2.new(1, 0, 1, 0), "fromScale")
    assert(UDim2.fromOffset(1, 2) == UDim2.new(0, 1, 0, 2), "fromOffset")
    assert(UDim2.fromOffset(1, 2) ~= UDim2.fromOffset(2, 1), "different values differ")
    assert(UDim.new(0.5, 3) == UDim.new(0.5, 3), "UDim by value")
    assert(UDim2.new() == UDim2.fromScale(0, 0), "missing arguments are 0")
    print("PASS")
end

print()
print("=== 2. Vector2 - zero, one, 값으로 비교 ===")
do
    assert(Vector2.new(1, 2).X == 1 and Vector2.new(1, 2).Y == 2, "fields")
    assert(Vector2.zero == Vector2.new(0, 0), "zero")
    assert(Vector2.one == Vector2.new(1, 1), "one")
    print("PASS")
end

print()
print("=== 3. Color3 - new는 0~1, fromRGB는 0~255 ===")
do
    assert(Color3.fromRGB(255, 0, 0) == Color3.new(1, 0, 0), "fromRGB")
    const c = Color3.new(0.25, 0.5, 1)
    assert(c.R == 0.25 and c.G == 0.5 and c.B == 1, "fields")
    print("PASS")
end

print()
print("=== 4. tostring은 비지 않는다 ===")
do
    for _, value in { UDim.new(1, 2), UDim2.new(1, 2, 3, 4), Vector2.new(1, 2), Color3.new(1, 0, 0) } do
        assert(tostring(value) ~= "" and not string.find(tostring(value), "table: "), tostring(value))
    end
    print("PASS")
end

print()
print("=== ALL PASS ===")
