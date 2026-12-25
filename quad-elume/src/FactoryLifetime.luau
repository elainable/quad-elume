const QuadTypes = require("../luau_packages/quad_types")
const Instance = require("./Instance")

return function(quad: QuadTypes.Quad)
    const holder: { [any]: Instance.Instance } = setmetatable({}, { __mode = "k" })

    function quad.Backend.holdLifetime(inst: Instance.Instance, value: any)
        if type(inst) ~= "table" or not inst._claimed then
            error("bindLifetime: not a quad-elume inst", 2)
        end

        inst._held[value] = true
        holder[value] = inst
    end

    function quad.Backend.releaseLifetime(value: any)
        const node = holder[value]

        if node then
            node._held[value] = nil
            holder[value] = nil
        end
    end

    function quad.Backend.isHeld(value: any): boolean
        const node = if value == nil then nil else holder[value]
        return node ~= nil and not node._destroyed
    end

    function quad.Backend.isHeldBy(value: any, inst: any): boolean
        return value ~= nil and holder[value] == inst
    end
end
