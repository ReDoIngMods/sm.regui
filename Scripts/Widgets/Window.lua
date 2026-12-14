local WindowClass = sm.regui.instances.defineClass("ReGui.Window", "A window with a caption bar that can be dragged and resized. Its children go inside the window.", "ReGui.Label")

WindowClass.widgetType = "Window"
WindowClass.layoutDefaults = { NeedKey = false, NeedMouse = true }

function WindowClass:onInit()
    self:defineProperty("movable",  { "boolean" }, "Whether the window can be dragged by its caption bar.")
    self:defineProperty("snap",     { "boolean" }, "Whether the window snaps to the edges of its parent and of other windows while it is dragged.")
    self:defineProperty("minSize",  { "Vector2" }, "The smallest size the window can be resized to.")
    self:defineProperty("maxSize",  { "Vector2" }, "The largest size the window can be resized to.")
end

function WindowClass:onCreate()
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

function WindowClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = WindowClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    -- The window template of the game starts out unmovable, so the value is always written.
    layout.Movable = self.movable

    if self.snap or self.changedProperties.snap then
        layout.Snap = self.snap
    end

    layout.MinSize = string.format("%d %d", self.minSize.x, self.minSize.y)
    layout.MaxSize = string.format("%d %d", self.maxSize.x, self.maxSize.y)

    return layout
end
