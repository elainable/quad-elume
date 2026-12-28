const QuadTypes = require("../luau_packages/quad_types")
const FactoryElement = require("./FactoryElement")
const FactoryLifetime = require("./FactoryLifetime")
const FactoryHandler = require("./FactoryHandler")
const FactoryNative = require("./FactoryNative")
const FactoryMetadata = require("./FactoryMetadata")
const FactoryTime = require("./FactoryTime")
const FactoryTween = require("./FactoryTween")
const FactoryModifier = require("./FactoryModifier")

return function(quad: QuadTypes.Quad)
    const factory = {}

    factory.Instance = require("./Instance")
    factory.UDim = require("./UDim")
    factory.UDim2 = require("./UDim2")
    factory.Vector2 = require("./Vector2")
    factory.Color3 = require("./Color3")
    factory.ColorSequence = require("./ColorSequence")
    factory.ColorSequenceKeypoint = require("./ColorSequenceKeypoint")
    factory.NumberSequence = require("./NumberSequence")
    factory.NumberSequenceKeypoint = require("./NumberSequenceKeypoint")

    factory.Elem = FactoryElement(quad)

    const modifier = FactoryModifier(quad)
    factory.Modifier = modifier.Modifier
    factory.Spread = modifier.Spread

    const tween = FactoryTween(quad)
    factory.Tween = tween.Tween
    factory.isTween = tween.isTween
    factory.Animate = tween.Animate

    FactoryLifetime(quad)
    FactoryHandler(quad)
    FactoryNative(quad)
    FactoryMetadata(quad)
    FactoryTime(quad)

    return table.freeze(factory)
end
