const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)
const backend = quad.Backend

const node = quad.Elem "Frame" {}
const value = {}

backend.bindLifetime(node, value)
assert(backend.isHeld(value) == true)

backend.unbindLifetime(value)
assert(backend.isHeld(value) == false)
