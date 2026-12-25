local QuadTypes = require("./luau_packages/quad_types")
local TypeVersionCheck = require("./luau_packages/type_version_check")

local VERSION_PATTERN = "4.1^.0^"
local VERSION = "4.1.0"

local function QuadElume<T>(quad: T)
	const q = quad :: any
	-- surface tag so raises below blame the caller's line
	-- Ref: H-238
	q.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, QuadElume)
	-- runtime version gate - errors climb to the consumer's
	-- UseProvider line (UseProvider is the outermost tagged frame)
	-- Ref: H-306 (a)
	if type(q.Version) ~= "string" or not TypeVersionCheck.matchesPattern(q.Version, VERSION_PATTERN) then
		q.errorNamespace.errorBefore(
			`Quad0228 quad-roblox: requires a quad-base matching version pattern '{VERSION_PATTERN}' (got '{tostring(
				q.Version
			)}')`,
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end

	q.Backend.provider = table.freeze({ name = "quad-elume", version = VERSION })

	return require("@self/Provider")
end

return {
	QuadElume = QuadElume,
}
