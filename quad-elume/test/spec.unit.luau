const UDim2 = require("../src/UDim2")
const Color3 = require("../src/Color3")

assert(UDim2.fromScale(1, 1) == UDim2.new(1, 0, 1, 0))
assert(UDim2.fromOffset(1, 2) ~= UDim2.fromOffset(2, 1))
assert(Color3.fromRGB(255, 0, 0) == Color3.new(1, 0, 0))
