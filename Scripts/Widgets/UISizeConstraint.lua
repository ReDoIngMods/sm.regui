--- Limits the size of its parent.
local UISizeConstraintClass = sm.regui.instances.defineInstanceClass("ReGui.UISizeConstraint", "ReGui.UIComponent")
UISizeConstraintClass.uniqueKind = "UISizeConstraint"
UISizeConstraintClass.resolveOrder = 2

---@property minSize The smallest width and height of the widget, in 720 units.
---@property maxSize The largest width and height of the widget, in 720 units.
function UISizeConstraintClass:onInit()
    self:defineProperty("minSize", { "Vector2" })
    self:defineProperty("maxSize", { "Vector2" })
end

---@param self ReGui.UISizeConstraint
function UISizeConstraintClass.onCreate(self)
    self.propertyValues.minSize = sm.regui.Vector2.new(0, 0)
    self.propertyValues.maxSize = sm.regui.Vector2.new(1000000, 1000000)
end

---@param self ReGui.UISizeConstraint
function UISizeConstraintClass.onResolveSize(self, width, height)
    return
        sm.util.clamp(width, self.minSize.x, self.maxSize.x),
        sm.util.clamp(height, self.minSize.y, self.maxSize.y)
end
