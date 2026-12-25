const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

const name = quad.Source("A")
const frame = quad.Elem "Frame" { Name = name }

assert(frame.Name == "A")

name:Set("B")

assert(frame.Name == "B")
