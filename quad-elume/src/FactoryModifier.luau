const QuadTypes = require("../luau_packages/quad_types")
const InstanceClass = require("./InstanceClass")

-- The class-first constructors quad-base leaves to the provider: `q.Modifier "Frame" { ... }` is a property bundle
-- tagged with its class, `q.Spread "Frame" { ... }` a piece of an element table (events and children too)
return function(quad: QuadTypes.Quad)
    const raw: any = (quad :: any).Raw

    const function check(fn: string, className: any)
        if type(className) ~= "string" or (InstanceClass :: any)[className] == nil then
            error(`quad-elume: {fn}: no class named '{tostring(className)}'`, 3)
        end
    end

    return {
        Modifier = function<K>(className: InstanceClass.InstanceClassName & K): (...index<InstanceClass.InstancePropsMap, K>) -> any
            check("Modifier", className)
            return raw.Modifier.TypedFactory(className)
        end,
        Spread = function<K>(className: InstanceClass.InstanceClassName & K): (props: index<InstanceClass.InstancePropsMap, K>) -> any
            check("Spread", className)
            return raw.Spread
        end,
    }
end
