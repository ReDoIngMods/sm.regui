--- Tells a list layout how its parent grows, shrinks and aligns.
local UIFlexItemClass = sm.regui.instances.defineInstanceClass("ReGui.UIFlexItem", "ReGui.UIComponent")
UIFlexItemClass.uniqueKind = "UIFlexItem"

---@property flexMode          None keeps the size, Grow and Shrink use free or missing space, Fill does both from a size of zero, Custom uses the ratios.
---@property growRatio         How much of the free space the widget takes, compared to the other growing widgets, when the flex mode is Custom.
---@property shrinkRatio       How much of the missing space the widget gives up, compared to the other shrinking widgets, when the flex mode is Custom.
---@property itemLineAlignment How the widget is aligned across the list, overriding the list. Automatic uses the list's setting.
function UIFlexItemClass:onInit()
    self:defineProperty("flexMode",          { "string" })
    self:defineProperty("growRatio",         { "number" })
    self:defineProperty("shrinkRatio",       { "number" })
    self:defineProperty("itemLineAlignment", { "string" })

    self:setPropertyOptions("flexMode", { "None", "Shrink", "Grow", "Fill", "Custom" })
    self:setPropertyOptions("itemLineAlignment", { "Automatic", "Start", "Center", "End", "Stretch" })
end

---@param self ReGui.UIFlexItem
function UIFlexItemClass.onCreate(self)
    self.propertyValues.flexMode = "None"
    self.propertyValues.growRatio = 0
    self.propertyValues.shrinkRatio = 0
    self.propertyValues.itemLineAlignment = "Automatic"
end
