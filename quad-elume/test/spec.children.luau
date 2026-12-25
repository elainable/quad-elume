const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

const a = quad.Elem "Frame" { Name = "A" }
const b = quad.Elem "Frame" { Name = "B" }
const parent = quad.Elem "Frame" { a, b }

assert(a.Parent == parent)
assert(parent._children[1] == a)
assert(parent._children[2] == b)
