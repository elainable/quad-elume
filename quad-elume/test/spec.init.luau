const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src").QuadElume

const q: any = Quad.NewModule():UseProvider(QuadElume)
assert(q:UseProvider(QuadElume) == q)
assert(not pcall(function() q:UseProvider(function() return {} end) end))
assert(q.Backend.provider.name == "quad-elume")
