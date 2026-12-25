const QuadTypes = require("../luau_packages/quad_types")
const FactoryElement = require("./FactoryElement")
const FactoryLifetime = require("./FactoryLifetime")
const FactoryHandler = require("./FactoryHandler")

return function(quad: QuadTypes.Quad): QuadTypes.Backend
    const factory = {}
    factory.Elem = FactoryElement(quad)

    FactoryLifetime(quad)
    FactoryHandler(quad)

    return table.freeze(factory)
end
