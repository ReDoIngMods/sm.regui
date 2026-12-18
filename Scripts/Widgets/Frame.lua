--- A skinned widget container.
local FrameClass = sm.regui.instances.defineInstanceClass("ReGui.Frame", "ReGui.GuiObject")

---@property skin MyGUI skin used to draw the frame.
function FrameClass:onInit()
    self:defineProperty("skin", { "string" })
end

---@param self ReGui.Frame
function FrameClass.onCreate(self)
    FrameClass.super.onCreate(self)

    self.propertyValues.skin = "WhiteSkin"
end

---@param self ReGui.Frame
function FrameClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = FrameClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin

    return layout
end
