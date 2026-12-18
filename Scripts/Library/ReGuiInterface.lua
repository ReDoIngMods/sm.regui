--- Root interface that owns a JsonGui.
local InterfaceClass = sm.regui.instances.defineInstanceClass("ReGui.ReGuiInterface")

function InterfaceClass:onInit()
    self:setParentable(false)
    self:setCustomPropertiesAllowed(false)
    --- The JsonGui the interface draws to.
    self:defineField("gui", "JsonGui")
end

---@param self ReGui.ReGuiInterface
function InterfaceClass.onCreate(self)
    self.gui = sm.jsonGui.createGui({ name = self.name })
end

---@param self ReGui.ReGuiInterface
---@diagnostic disable-next-line: unused-local
function InterfaceClass.onRender(self, screenWidth, screenHeight, isRoot)
    local children = sm.regui.uiLayout.renderChildren(self, screenWidth, screenHeight)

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
    return sm.regui.instances.createInstance("ReGui.ReGuiInterface") --[[@as ReGui.ReGuiInterface]]
end

--- Creates a root interface that owns a JsonGui. Shorthand for `sm.regui.instances.createInstance("ReGui.ReGuiInterface")`.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "createGui",
    returnType = "ReGui.ReGuiInterface"
})
