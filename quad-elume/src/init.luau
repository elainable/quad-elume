local QuadTypes = require("./luau_packages/quad_types")
local TypeVersionCheck = require("./luau_packages/type_version_check")

const Factory = require("@self/Factory")

local VERSION_PATTERN = "4.1^.0^"
local VERSION = "4.1.0"

local function QuadElume(quad: QuadTypes.Quad)
	-- surface tag so raises below blame the caller's line
	-- Ref: H-238
	quad.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, QuadElume)
	-- runtime version gate - errors climb to the consumer's
	-- UseProvider line (UseProvider is the outermost tagged frame)
	-- Ref: H-306 (a)
    if type(quad.Version) ~= "string" or not TypeVersionCheck.matchesPattern(quad.Version, VERSION_PATTERN) then
        quad.errorNamespace.errorBefore(
            `Quad0228 quad-elume: requires a quad-base matching version pattern '{VERSION_PATTERN}' (got '{quad.Version}')`,
            QuadTypes.ERROR_LEVEL_SURFACE
        )
    end

    quad.Backend.provider = table.freeze({ name = "quad-elume", version = VERSION })
    quad.Backend.nativeClaim = function(inst)
        inst.claimed = true
    end

    return Factory(quad)
end

return {
    QuadElume = QuadElume,
}
