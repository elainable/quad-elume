const QuadTypes = require("../luau_packages/quad_types")

return function(quad: QuadTypes.Quad)
    quad.Dispatch.addHandler({
        name = "Property",
        keyType = "string",
        priority = quad.Dispatch.HANDLER_PRIORITY_NORMAL,
        isHandlable = function(node: any, key: any, value: any): boolean
            return type(key) == "string" and key ~= "Parent"
        end,
        process = function(node: any, key: any, value: any, index: number)
            node[key] = value
            return function() end
        end,
    })
end
