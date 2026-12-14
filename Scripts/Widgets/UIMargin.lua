local UIMarginClass = sm.regui.instances.defineClass("ReGui.UIMargin", "Adds empty space around its parent, which a layout of the grandparent keeps clear.", "ReGui.UIComponent")

UIMarginClass.uniqueKind = "UIMargin"

function UIMarginClass:onInit()
    self:defineProperty("marginTop",    { "UDim" }, "The space above the widget, relative to the height of its container.")
    self:defineProperty("marginBottom", { "UDim" }, "The space below the widget, relative to the height of its container.")
    self:defineProperty("marginLeft",   { "UDim" }, "The space left of the widget, relative to the width of its container.")
    self:defineProperty("marginRight",  { "UDim" }, "The space right of the widget, relative to the width of its container.")
end

function UIMarginClass:onCreate()
    self.propertyValues.marginTop = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginBottom = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginLeft = sm.regui.UDim.new(0, 0)
    self.propertyValues.marginRight = sm.regui.UDim.new(0, 0)
end
