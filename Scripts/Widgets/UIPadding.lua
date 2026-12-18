--- Insets the area in which the children of its parent are placed.
local UIPaddingClass = sm.regui.instances.defineInstanceClass("ReGui.UIPadding", "ReGui.UIComponent")
UIPaddingClass.uniqueKind = "UIPadding"

---@property paddingTop    The inset from the top edge, relative to the height of the parent.
---@property paddingBottom The inset from the bottom edge, relative to the height of the parent.
---@property paddingLeft   The inset from the left edge, relative to the width of the parent.
---@property paddingRight  The inset from the right edge, relative to the width of the parent.
function UIPaddingClass:onInit()
    self:defineProperty("paddingTop",    { "UDim" })
    self:defineProperty("paddingBottom", { "UDim" })
    self:defineProperty("paddingLeft",   { "UDim" })
    self:defineProperty("paddingRight",  { "UDim" })
end

---@param self ReGui.UIPadding
function UIPaddingClass.onCreate(self)
    self.propertyValues.paddingTop = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingBottom = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingLeft = sm.regui.UDim.new(0, 0)
    self.propertyValues.paddingRight = sm.regui.UDim.new(0, 0)
end

---@param self ReGui.UIPadding
function UIPaddingClass.onGetPadding(self, width, height)
    return
        self.paddingLeft:resolve(width),
        self.paddingTop:resolve(height),
        self.paddingRight:resolve(width),
        self.paddingBottom:resolve(height)
end
