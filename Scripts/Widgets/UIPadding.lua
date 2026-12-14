local UIPaddingClass = sm.regui.instances.defineClass("ReGui.UIPadding", "Insets the area in which the children of its parent are placed.", "ReGui.UIComponent")

UIPaddingClass.uniqueKind = "UIPadding"

function UIPaddingClass:onInit()
    self:defineProperty("paddingTop",    { "UDim" }, "The inset from the top edge, relative to the height of the parent.")
    self:defineProperty("paddingBottom", { "UDim" }, "The inset from the bottom edge, relative to the height of the parent.")
    self:defineProperty("paddingLeft",   { "UDim" }, "The inset from the left edge, relative to the width of the parent.")
    self:defineProperty("paddingRight",  { "UDim" }, "The inset from the right edge, relative to the width of the parent.")
end

function UIPaddingClass:onCreate()
    self.propertyValues.paddingTop = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingBottom = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingLeft = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingRight = sm.regui.UDim.new(0, 0)
end
