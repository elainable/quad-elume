--[[
	Provider install - `quad:UseProvider(QuadElume)` puts the backend into a quad module once and names it.
	Contract: docs/reference/extend/01-backend-provider-contract.md.
]]

const fake = require("./fake")
const Quad = require("../luau_packages/quad_base")
const QuadElume = require("../src").QuadElume

print("=== 1. 설치 - provider 이름과 버전, 같은 provider를 다시 넣으면 그대로 ===")
do
    const quad: any = fake.newQuad()
    assert(quad.Backend.provider.name == "quad-elume", "provider name")
    assert(type(quad.Backend.provider.version) == "string", "provider version")
    assert(quad:UseProvider(QuadElume) == quad, "the same provider again is a no-op")
    print("PASS")
end

print()
print("=== 2. 다른 provider로 바꿔 끼우면 에러 ===")
do
    const quad: any = Quad.NewModule():UseProvider(QuadElume)
    assert(
        not pcall(function()
            quad:UseProvider(function()
                return {}
            end)
        end),
        "a second provider is refused"
    )
    print("PASS")
end

print()
print("=== 3. Backend op 스무 개가 전부 채워진다 ===")
do
    const quad: any = fake.newQuad()
    for _, op in {
        "nativeInsert",
        "nativeExtract",
        "nativeRemove",
        "nativeMove",
        "nativeSwap",
        "nativeDispose",
        "isInst",
        "onDestroying",
        "nativeClaim",
        "isClaimed",
        "nativeFindChild",
        "holdLifetime",
        "releaseLifetime",
        "isHeld",
        "isHeldBy",
        "addTag",
        "removeTag",
        "setAttr",
        "setTimeout",
        "clearTimeout",
    } do
        assert(type(quad.Backend[op]) == "function", op)
    end
    print("PASS")
end

print()
print("=== ALL PASS ===")
