const QuadTypes = require("../luau_packages/quad_types")
const InstanceClass = require("./InstanceClass")
const InstanceEvent = require("./InstanceEvent")
const TweenPlayer = require("./TweenPlayer")

return function(quad: QuadTypes.Quad)
    quad.Dispatch.addHandler({
        name = "Property",
        keyType = "string",
        priority = quad.Dispatch.HANDLER_PRIORITY_NORMAL,
        isHandlable = function(inst, key, value): boolean
            return type(key) == "string" and (InstanceClass :: any)[inst.ClassName][key] ~= nil
        end,
        process = function(inst: any, key: any, value: any, index: number)
            return TweenPlayer.write(inst, key, value)
        end,
    })

    quad.Dispatch.addHandler({
        name = "InstanceChild",
        keyType = "number",
        priority = quad.Dispatch.HANDLER_PRIORITY_NORMAL,
        isHandlable = function(_, _, value): boolean
            return quad.Backend.isInst(value)
        end,
        process = function(inst: any, key: any, child: any, index: number)
            quad.Bookkeeping.claimOwnerAt(child, inst, key)
            quad.Bookkeeping.setOffsetSource(inst, key, quad.None)
            quad.Backend.nativeInsert(inst, quad.Bookkeeping.getOffsetAt(inst, key), { child })
            quad.Bookkeeping.setLength(inst, key, 1, inst)

            return function(nextValue: any?, retracting: boolean)
                if nextValue == child then
                    return
                end

                quad.Backend.nativeExtract(inst, 0, { child })
                quad.Bookkeeping.setEmpty(inst, key)
                quad.Bookkeeping.releaseOwner(child, inst)
            end
        end,
    })

    quad.Dispatch.addHandler({
        name = "Event",
        keyType = "string",
        priority = quad.Dispatch.HANDLER_PRIORITY_NORMAL + 1,
        isHandlable = function(node: any, key: any, value: any): boolean
            return type(key) == "string" and type(value) == "function" and InstanceEvent.has(node.ClassName, key)
        end,
        process = function(inst, key, value, index)
            inst[key] = value
            return function()
                inst[key] = nil
            end
        end,
    })
end
