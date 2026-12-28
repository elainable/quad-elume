const TweenEasing = require("./TweenEasing")

export type Style = TweenEasing.Style
export type Direction = TweenEasing.Direction
export type Override = "Cancel" | "Finish"
export type Callback<T> = (inst: any, prop: string, value: T) -> ()

export type Options<T> = {
    read Value: T,
    read Time: number?,
    read Style: Style?,
    read Direction: Direction?,
    read RepeatCount: number?,
    read Reverses: boolean?,
    read DelayTime: number?,
    read Override: Override?,
    read Dedup: boolean?,
    read Started: Callback<T>?,
    read Completed: Callback<T>?,
    read Cancelled: Callback<T>?,
}

export type Tween<T> = Options<T> & {
    read __quadTween: true,
    Mapped: <U>(self: Tween<T>, fn: (T) -> U) -> Tween<U>,
}

const NUMBERS = { "Time", "RepeatCount", "DelayTime" }
const BOOLEANS = { "Reverses", "Dedup" }
const CALLBACKS = { "Started", "Completed", "Cancelled" }
const KNOWN: { [string]: boolean } = { Value = true, Style = true, Direction = true, Override = true }
for _, list in { NUMBERS, BOOLEANS, CALLBACKS } do
    for _, name in list do
        KNOWN[name] = true
    end
end

const meta = {}
meta.__index = meta
meta.__quadTween = true

const Tween = {}

-- Checks every option but Value, `level` points the error at the caller's line
function Tween.check(opts: { [any]: any }, level: number)
    for key in opts do
        if not KNOWN[key] then
            error(`quad-elume: Tween: unknown option '{tostring(key)}'`, level + 1)
        end
    end
    for _, name in NUMBERS do
        if opts[name] ~= nil and type(opts[name]) ~= "number" then
            error(`quad-elume: Tween: {name} must be a number (got {typeof(opts[name])})`, level + 1)
        end
    end
    for _, name in BOOLEANS do
        if opts[name] ~= nil and type(opts[name]) ~= "boolean" then
            error(`quad-elume: Tween: {name} must be a boolean (got {typeof(opts[name])})`, level + 1)
        end
    end
    for _, name in CALLBACKS do
        if opts[name] ~= nil and type(opts[name]) ~= "function" then
            error(`quad-elume: Tween: {name} must be a function (got {typeof(opts[name])})`, level + 1)
        end
    end
    if not TweenEasing.has(opts.Style or "Quad", opts.Direction or "Out") then
        error(`quad-elume: Tween: no easing '{tostring(opts.Style)}' '{tostring(opts.Direction)}'`, level + 1)
    end
    if opts.Override ~= nil and opts.Override ~= "Cancel" and opts.Override ~= "Finish" then
        error(`quad-elume: Tween: Override must be "Cancel" or "Finish"`, level + 1)
    end
end

function Tween.is(value: any): boolean
    return type(value) == "table" and getmetatable(value) == meta
end

-- A value to move a property to, used where a plain value goes
function Tween.new<T>(opts: Options<T>, level: number?): Tween<T>
    const at = (level or 1) + 1
    if type(opts) ~= "table" then
        error(`quad-elume: Tween: options must be a table (got {typeof(opts)})`, at)
    end
    if opts.Value == nil then
        error("quad-elume: Tween: Value is required", at)
    end
    if Tween.is(opts.Value) then
        error("quad-elume: Tween: Value must be a plain value, not another Tween", at)
    end
    Tween.check(opts :: any, at)
    const value: any = setmetatable(table.clone(opts :: any), meta)
    return table.freeze(value)
end

-- The same options moving to fn(Value)
function meta.Mapped(self: any, fn: (any) -> any): any
    const opts: any = {}
    for key, value in self do
        opts[key] = value
    end
    opts.Value = fn(self.Value)
    return Tween.new(opts, 2)
end

return table.freeze(Tween)
