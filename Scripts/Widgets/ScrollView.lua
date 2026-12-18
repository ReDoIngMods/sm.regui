--- A panel that scrolls the widgets inside it.
local ScrollViewClass = sm.regui.instances.defineInstanceClass("ReGui.ScrollView", "ReGui.GuiObject")
ScrollViewClass.widgetType = "ScrollViewPanel"
ScrollViewClass.layoutDefaults = {
    NeedMouse = true,
    NeedKey = false
}

---@property skin           MyGUI skin of the panel and its scroll bar.
---@property bottomAnchored Whether the view stays at the bottom as content is added, like a chat log.
---@property gridItemSize   The size of the children when `layoutRule` is Grid.
function ScrollViewClass:onInit()
    self:defineProperty("skin",           { "string"  })
    self:defineProperty("bottomAnchored", { "boolean" })
    self:defineProperty("gridItemSize",   { "Vector2" })
end

---@param self ReGui.ScrollView
function ScrollViewClass.onCreate(self)
    ScrollViewClass.super.onCreate(self)

    self.propertyValues.skin = "LogScrollView"
    self.propertyValues.layoutRule = "Vertical"
    self.propertyValues.bottomAnchored = false
    self.propertyValues.gridItemSize = sm.regui.Vector2.new(100, 100)
end

---@param self ReGui.ScrollView
function ScrollViewClass.onRender(self, parentWidth, parentHeight, isRoot)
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
