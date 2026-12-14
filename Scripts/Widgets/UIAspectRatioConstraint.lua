local UIAspectRatioConstraintClass = sm.regui.instances.defineClass("ReGui.UIAspectRatioConstraint", "Keeps the width and the height of its parent in a fixed ratio.", "ReGui.UIComponent")

UIAspectRatioConstraintClass.uniqueKind = "UIAspectRatioConstraint"

function UIAspectRatioConstraintClass:onInit()
    self:defineProperty("aspectRatio",  { "number" }, "The width divided by the height to keep.")
    self:defineProperty("aspectType",   { "string" }, "FitWithinMaxSize shrinks the widget to the ratio inside its size; ScaleWithParentSize derives one axis from the other.")
    self:defineProperty("dominantAxis", { "string" }, "The axis that is kept when the aspect type is ScaleWithParentSize.")

    self:setPropertyOptions("aspectType", { "FitWithinMaxSize", "ScaleWithParentSize" })
    self:setPropertyOptions("dominantAxis", { "Width", "Height" })
end

function UIAspectRatioConstraintClass:onCreate()
    self.propertyValues.aspectRatio = 1
    self.propertyValues.aspectType = "FitWithinMaxSize"
    self.propertyValues.dominantAxis = "Width"
end
