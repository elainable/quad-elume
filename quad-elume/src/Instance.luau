export type QuadElumeInstance = {
    ClassName: string,
    Name: string,
    Parent: QuadElumeInstance?,

    _children: { QuadElumeInstance },
    _claimed: boolean,
    _held: { [any]: boolean },
    _destroyed: boolean,
}

const instance = {}

function instance.new(className: string, parent: QuadElumeInstance?): QuadElumeInstance
    return {
        ClassName = className,
        Name = className,
        Parent = parent,

        _children = {},
        _claimed = false,
        _held = {},
        _destroyed = false,
    }
end

return table.freeze(instance)
