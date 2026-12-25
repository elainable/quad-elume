export type QuadElumeInstance = {
    className: string,
    name: string,
    parent: QuadElumeInstance?,
    children: {
        [number]: QuadElumeInstance,
    },

    claimed: boolean,
    held: { [any]: boolean },
    destroyed: boolean,
}

const instance = {}

function instance.new(className: string, parent: QuadElumeInstance?): QuadElumeInstance
    return {
        className = className,
        name = className,
        parent = parent,
        children = {},

        claimed = false,
        held = {},
        destroyed = false,
    }
end

return table.freeze(instance)
