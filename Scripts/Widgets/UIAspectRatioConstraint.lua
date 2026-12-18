--- Keeps the width and the height of its parent in a fixed ratio.
local UIAspectRatioConstraintClass = sm.regui.instances.defineInstanceClass("ReGui.UIAspectRatioConstraint", "ReGui.UIComponent")
UIAspectRatioConstraintClass.uniqueKind = "UIAspectRatioConstraint"
UIAspectRatioConstraintClass.resolveOrder = 1

---@property aspectRatio  The width divided by the height to keep.
---@property aspectType   FitWithinMaxSize shrinks the widget to the ratio inside its size; ScaleWithParentSize derives one axis from the other.
---@property dominantAxis The axis that is kept when the aspect type is ScaleWithParentSize.
function UIAspectRatioConstraintClass:onInit()
    self:defineProperty("aspectRatio",  { "number" })
    self:defineProperty("aspectType",   { "string" })
    self:defineProperty("dominantAxis", { "string" })

    self:setPropertyOptions("aspectType",   { "FitWithinMaxSize", "ScaleWithParentSize" })
    self:setPropertyOptions("dominantAxis", { "Width",            "Height"              })
end

---@param self ReGui.UIAspectRatioConstraint
function UIAspectRatioConstraintClass.onCreate(self)
    self.propertyValues.aspectRatio = 1
    self.propertyValues.aspectType = "FitWithinMaxSize"
    self.propertyValues.dominantAxis = "Width"
end

---@param self ReGui.UIAspectRatioConstraint
function UIAspectRatioConstraintClass.onResolveSize(self, width, height)
    if width <= 0 or height <= 0 then
        return width, height
    end

    local ratio = math.max(self.aspectRatio, 0.0001)
    if self.aspectType == "FitWithinMaxSize" then
        if width / height > ratio then
            return height * ratio, height
        end

        return width, width / ratio
    end

    if self.dominantAxis == "Width" then
        return width, width / ratio
    end

    return height * ratio, height
end
