local instances = sm.regui.instances

local InterfaceClass = instances.defineClass("ReGui.ReGuiInterface", "Root interface that owns a JsonGui.")

function InterfaceClass:onInit()
    self:setParentable(false)
    self:setCustomPropertiesAllowed(false)
    self:defineField("gui", "JsonGui", "The JsonGui the interface draws to.")
end

function InterfaceClass:onCreate()
    self.gui = sm.jsonGui.createGui({ name = self.name })
end

function InterfaceClass:onRender(screenWidth, screenHeight, isRoot)
    local children = {}

    for _, child in ipairs(self:getChildren()) do
        children[#children + 1] = child.instanceClass.onRender(child, screenWidth, screenHeight, false)
    end

    local layout = {
        Type = "Widget",
        Skin = "PanelEmpty",
        Name = self.name,
        Anchor = "Center",
        x = 0,
        y = 0,
        width = screenWidth,
        height = screenHeight,
        LayoutRule = "Absolute",
        NeedMouse = false,
        InheritsPick = true
    }

    if #children > 0 then
        layout.Childs = children
    end

    return layout
end

---Creates a root interface that owns a JsonGui.
---@return ReGui.ReGuiInterface
function sm.regui.createGui()
    return instances.create("ReGui.ReGuiInterface")
end

MetaGenerator.defineFunction(sm.regui, {
    name = "createGui",
    description = "Creates a root interface that owns a JsonGui. Shorthand for `sm.regui.instances.create(\"ReGui.ReGuiInterface\")`.",
    returnType = "ReGui.ReGuiInterface"
})
