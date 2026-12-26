const Quad = require("../luau_packages/quad_base")
const quad: any = Quad.NewModule():UseProvider(require("../src").QuadElume)

-- tags and attributes from props, following States
do
    const hp = quad.Source(10)
    const frame = quad.Elem "Frame" {
        quad.Tag("enemy", "boss"),
        [quad.AttrKey("hp")] = hp,
    }

    assert(frame._tags.enemy and frame._tags.boss)
    assert(frame._attrs.hp == 10)

    hp:Set(3)
    assert(frame._attrs.hp == 3)

    quad.Backend.removeTag(frame, { "boss" })
    assert(frame._tags.enemy and not frame._tags.boss)

    quad.Backend.setAttr(frame, "hp", nil)
    assert(frame._attrs.hp == nil)
end

-- nativeFindChild matches Name, and ClassName when given
do
    const title = quad.Elem "TextLabel" { Name = "Title" }
    const icon = quad.Elem "ImageLabel" { Name = "Icon" }
    const parent = quad.Elem "Frame" { title, icon }

    assert(quad.Backend.nativeFindChild(parent, "Title") == title)
    assert(quad.Backend.nativeFindChild(parent, "Title", "TextLabel") == title)
    assert(quad.Backend.nativeFindChild(parent, "Title", "Frame") == nil)
    assert(quad.Backend.nativeFindChild(parent, "Nope") == nil)
end
