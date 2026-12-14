local ScrollViewClass = sm.regui.instances.defineClass("ReGui.ScrollView", "A panel that scrolls the widgets inside it.", "ReGui.GuiObject")

ScrollViewClass.widgetType = "ScrollViewPanel"
ScrollViewClass.layoutDefaults = { NeedMouse = true, NeedKey = false }

function ScrollViewClass:onInit()
    self:defineProperty("skin",           { "string"  }, "MyGUI skin of the panel and its scroll bar.")
    self:defineProperty("bottomAnchored", { "boolean" }, "Whether the view stays at the bottom as content is added, like a chat log.")
    self:defineProperty("gridItemSize",   { "Vector2" }, "The size of the children when `layoutRule` is Grid.")
end

function ScrollViewClass:onCreate()
    ScrollViewClass.super.onCreate(self)

    self.propertyValues.skin = "LogScrollView"
    self.propertyValues.layoutRule = "Vertical"
    self.propertyValues.bottomAnchored = false
    self.propertyValues.gridItemSize = sm.regui.Vector2.new(100, 100)
end

function ScrollViewClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = ScrollViewClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin

    if self.bottomAnchored or self.changedProperties.bottomAnchored then
        layout.BottomAnchored = self.bottomAnchored
    end

    if self.layoutRule == "Grid" then
        layout.GridItemSize = { width = self.gridItemSize.x, height = self.gridItemSize.y }
    end

    return layout
end
