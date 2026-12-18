--- A bar that fills from the left.
local ProgressBarClass = sm.regui.instances.defineInstanceClass("ReGui.ProgressBar", "ReGui.GuiObject")
ProgressBarClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property progress       How much of the bar is filled, from 0 to 1.
---@property backgroundSkin MyGUI skin of the bar behind the fill.
---@property fillSkin       MyGUI skin of the fill.
function ProgressBarClass:onInit()
    self:defineProperty("progress",       { "number" })
    self:defineProperty("backgroundSkin", { "string" })
    self:defineProperty("fillSkin",       { "string" })
end

---@param self ReGui.ProgressBar
function ProgressBarClass.onCreate(self)
    ProgressBarClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(360, 24)
    self.propertyValues.progress = 0.5
    self.propertyValues.backgroundSkin = "DressbotProgressBackground"
    self.propertyValues.fillSkin = "DressbotProgress"
end

---@param self ReGui.ProgressBar
function ProgressBarClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ProgressBarClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = "PanelEmpty"

    local progress = math.max(0, math.min(1, self.progress))
    local fillInset = 1

    local parts = {
        {
            Type = "ProgressBar",
            Skin = self.backgroundSkin,
            Name = self.name .. "Background",

            NeedMouse = false,
            NeedKey = false,

            x = 0,
            y = 0,

            width = layout.width,
            height = layout.height
        },

        {
            Type = "Widget",
            Skin = self.fillSkin,
            Name = self.name .. "Fill",

            NeedMouse = false,
            NeedKey = false,

            x = 0,
            y = fillInset,

            width = layout.width * progress,
            height = math.max(0, layout.height - fillInset * 4)
        }
    }

    if layout.Childs then
        for i = 1, #layout.Childs do
            parts[#parts + 1] = layout.Childs[i]
        end
    end

    layout.Childs = parts

    return layout
end
