--- A window with a caption bar that can be dragged and resized. Its children go inside the window.
local WindowClass = sm.regui.instances.defineInstanceClass("ReGui.Window", "ReGui.Label")
WindowClass.widgetType = "Window"
WindowClass.layoutDefaults = {
    NeedKey = false,
    NeedMouse = true
}

---@property movable Whether the window can be dragged by its caption bar.
---@property snap    Whether the window snaps to the edges of its parent and of other windows while it is dragged.
---@property minSize The smallest size the window can be resized to.
---@property maxSize The largest size the window can be resized to.
function WindowClass:onInit()
    self:defineProperty("movable",  { "boolean" })
    self:defineProperty("snap",     { "boolean" })
    self:defineProperty("minSize",  { "Vector2" })
    self:defineProperty("maxSize",  { "Vector2" })
end

---@param self ReGui.Window
function WindowClass.onCreate(self)
    WindowClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(300, 200)
    self.propertyValues.skin = "Window"
    self.propertyValues.text = "Window"
    self.propertyValues.textAlign = "Center"
    self.propertyValues.movable = true
    self.propertyValues.snap = false
    self.propertyValues.minSize = sm.regui.Vector2.new(50, 50)
    self.propertyValues.maxSize = sm.regui.Vector2.new(2000, 2000)
end

---@param self ReGui.Window
function WindowClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = WindowClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Movable = self.movable

    if self.snap or self.changedProperties.snap then
        layout.Snap = self.snap
    end

    layout.MinSize = string.format("%d %d", self.minSize.x, self.minSize.y)
    layout.MaxSize = string.format("%d %d", self.maxSize.x, self.maxSize.y)
    return layout
end
