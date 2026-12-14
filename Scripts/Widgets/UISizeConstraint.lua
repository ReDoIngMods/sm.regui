local UISizeConstraintClass = sm.regui.instances.defineClass("ReGui.UISizeConstraint", "Limits the size of its parent.", "ReGui.UIComponent")

UISizeConstraintClass.uniqueKind = "UISizeConstraint"

function UISizeConstraintClass:onInit()
    self:defineProperty("minSize", { "Vector2" }, "The smallest width and height of the widget, in 720 units.")
    self:defineProperty("maxSize", { "Vector2" }, "The largest width and height of the widget, in 720 units.")
end

function UISizeConstraintClass:onCreate()
    self.propertyValues.minSize = sm.regui.Vector2.new(0, 0)
    self.propertyValues.maxSize = sm.regui.Vector2.new(1000000, 1000000)
end
