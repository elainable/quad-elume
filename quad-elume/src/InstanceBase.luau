export type DestroyingConnection = {
    read Connected: boolean,
    read Disconnect: (self: DestroyingConnection) -> (),
    read _fn: () -> (),
}

export type InstanceBase = {
    ClassName: string,
    Name: string,
    Parent: InstanceBase?,

    read _children: { InstanceBase },
    read _claimed: boolean,
    read _held: { [any]: boolean },
    read _destroyed: boolean,
    read _destroying: { DestroyingConnection },
    read _tags: { [string]: true },
    read _attrs: { [string]: any },

    [string | number]: any,
}

const InstanceBase = {}

function InstanceBase.new<T>(className: string): InstanceBase & T
    return {
        ClassName = className,
        Name = className,
        Parent = nil,

        _children = {},
        _claimed = false,
        _held = {},
        _destroyed = false,
        _destroying = {},
        _tags = {},
        _attrs = {},
    } :: any
end

return table.freeze(InstanceBase)
