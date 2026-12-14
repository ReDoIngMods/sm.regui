local UIFlexItemClass = sm.regui.instances.defineClass("ReGui.UIFlexItem", "Tells a list layout how its parent grows, shrinks and aligns.", "ReGui.UIComponent")

UIFlexItemClass.uniqueKind = "UIFlexItem"

function UIFlexItemClass:onInit()
    self:defineProperty("flexMode",          { "string" }, "None keeps the size, Grow and Shrink use free or missing space, Fill does both from a size of zero, Custom uses the ratios.")
    self:defineProperty("growRatio",         { "number" }, "How much of the free space the widget takes, compared to the other growing widgets, when the flex mode is Custom.")
    self:defineProperty("shrinkRatio",       { "number" }, "How much of the missing space the widget gives up, compared to the other shrinking widgets, when the flex mode is Custom.")
    self:defineProperty("itemLineAlignment", { "string" }, "How the widget is aligned across the list, overriding the list. Automatic uses the list's setting.")

    self:setPropertyOptions("flexMode", { "None", "Shrink", "Grow", "Fill", "Custom" })
    self:setPropertyOptions("itemLineAlignment", { "Automatic", "Start", "Center", "End", "Stretch" })
end

function UIFlexItemClass:onCreate()
    self.propertyValues.flexMode = "None"
    self.propertyValues.growRatio = 0
    self.propertyValues.shrinkRatio = 0
    self.propertyValues.itemLineAlignment = "Automatic"
end
