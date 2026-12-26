const QuadTypes = require("../luau_packages/quad_types")
const FactoryElement = require("./FactoryElement")
const FactoryLifetime = require("./FactoryLifetime")
const FactoryHandler = require("./FactoryHandler")
const FactoryNative = require("./FactoryNative")
const FactoryMetadata = require("./FactoryMetadata")
const FactoryTime = require("./FactoryTime")

return function(quad: QuadTypes.Quad)
    const factory = {}

    factory.Instance = require("./Instance")
    factory.UDim = require("./UDim")
    factory.UDim2 = require("./UDim2")
    factory.Vector2 = require("./Vector2")
    factory.Color3 = require("./Color3")

    factory.Elem = FactoryElement(quad)

    FactoryLifetime(quad)
    FactoryHandler(quad)
    FactoryNative(quad)
    FactoryMetadata(quad)
    FactoryTime(quad)

    return table.freeze(factory)
end
