--- Adds empty space around its parent, which a layout of the grandparent keeps clear.
local UIMarginClass = sm.regui.instances.defineInstanceClass("ReGui.UIMargin", "ReGui.UIComponent")
UIMarginClass.uniqueKind = "UIMargin"

---@property marginTop    The space above the widget, relative to the height of its container.
---@property marginBottom The space below the widget, relative to the height of its container.
---@property marginLeft   The space left of the widget, relative to the width of its container.
---@property marginRight  The space right of the widget, relative to the width of its container.
function UIMarginClass:onInit()
    self:defineProperty("marginTop",    { "UDim" })
    self:defineProperty("marginBottom", { "UDim" })
    self:defineProperty("marginLeft",   { "UDim" })
    self:defineProperty("marginRight",  { "UDim" })
end

---@param self ReGui.UIMargin
function UIMarginClass.onCreate(self)
    self.propertyValues.marginTop = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginBottom = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginLeft = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginRight = sm.regui.UDim.new(0, 0)
end

---@param self ReGui.UIMargin
function UIMarginClass.onGetMargin(self, containerWidth, containerHeight)
    return
        self.marginLeft:resolve(containerWidth),
        self.marginTop:resolve(containerHeight),
        self.marginRight:resolve(containerWidth),
        self.marginBottom:resolve(containerHeight)
end
