const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src").QuadElume

const quad: any = Quad.NewModule():UseProvider(QuadElume)

assert(quad:UseProvider(QuadElume) == quad)

assert(not pcall(function()
    quad:UseProvider(function() return {} end)
end))

assert(quad.Backend.provider.name == "quad-elume")
