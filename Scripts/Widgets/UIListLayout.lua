local UIListLayoutClass = sm.regui.instances.defineClass("ReGui.UIListLayout", "Places the children of its parent in a row or a column.", "ReGui.UIComponent")

UIListLayoutClass.uniqueKind = "UIListLayout"
UIListLayoutClass.layoutKind = true

function UIListLayoutClass:onInit()
    self:defineProperty("fillDirection",       { "string" }, "Whether the children are placed in a row (Horizontal) or a column (Vertical).")
    self:defineProperty("horizontalAlignment", { "string" }, "Where the children sit horizontally when there is free space.")
    self:defineProperty("verticalAlignment",   { "string" }, "Where the children sit vertically when there is free space.")
    self:defineProperty("sortOrder",           { "string" }, "Whether the children are ordered by their layout order or by their name.")
    self:defineProperty("padding",             { "UDim"   }, "The space between two children.")
    self:defineProperty("horizontalFlex",      { "string" }, "How free horizontal space is shared in a row: Fill grows the children, the Space modes spread them.")
    self:defineProperty("verticalFlex",        { "string" }, "How free vertical space is shared in a column: Fill grows the children, the Space modes spread them.")
    self:defineProperty("itemLineAlignment",   { "string" }, "How the children are aligned across the list. Automatic follows the alignment of the cross axis.")
    self:defineProperty("wraps",               { "boolean" }, "Whether children that do not fit continue on a new line.")

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("horizontalAlignment", { "Left", "Center", "Right" })
    self:setPropertyOptions("verticalAlignment", { "Top", "Center", "Bottom" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
    self:setPropertyOptions("horizontalFlex", { "None", "Fill", "SpaceAround", "SpaceBetween", "SpaceEvenly" })
    self:setPropertyOptions("verticalFlex", { "None", "Fill", "SpaceAround", "SpaceBetween", "SpaceEvenly" })
    self:setPropertyOptions("itemLineAlignment", { "Automatic", "Start", "Center", "End", "Stretch" })
end

function UIListLayoutClass:onCreate()
    self.propertyValues.fillDirection = "Vertical"
    self.propertyValues.horizontalAlignment = "Left"
    self.propertyValues.verticalAlignment = "Top"
    self.propertyValues.sortOrder = "LayoutOrder"
    self.propertyValues.padding = sm.regui.UDim.new(0, 0)
    self.propertyValues.horizontalFlex = "None"
    self.propertyValues.verticalFlex = "None"
    self.propertyValues.itemLineAlignment = "Automatic"
    self.propertyValues.wraps = false
end
