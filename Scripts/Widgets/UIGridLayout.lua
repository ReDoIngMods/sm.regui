local UIGridLayoutClass = sm.regui.instances.defineClass("ReGui.UIGridLayout", "Places the children of its parent in a grid of equally sized cells.", "ReGui.UIComponent")

UIGridLayoutClass.uniqueKind = "UIGridLayout"
UIGridLayoutClass.layoutKind = true

function UIGridLayoutClass:onInit()
    self:defineProperty("cellPadding",           { "UDim2"   }, "The space between two cells.")
    self:defineProperty("cellSize",              { "UDim2"   }, "The size of a cell, relative to the size of the parent.")
    self:defineProperty("fillDirection",         { "string"  }, "Whether the grid fills rows (Horizontal) or columns (Vertical) first.")
    self:defineProperty("fillDirectionMaxCells", { "integer" }, "The most cells in a row or a column, or 0 for as many as fit.")
    self:defineProperty("horizontalAlignment",   { "string"  }, "Where the grid sits horizontally in the parent.")
    self:defineProperty("verticalAlignment",     { "string"  }, "Where the grid sits vertically in the parent.")
    self:defineProperty("sortOrder",             { "string"  }, "Whether the children are ordered by their layout order or by their name.")
    self:defineProperty("startCorner",           { "string"  }, "The corner of the grid where the first child goes.")

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("horizontalAlignment", { "Left", "Center", "Right" })
    self:setPropertyOptions("verticalAlignment", { "Top", "Center", "Bottom" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
    self:setPropertyOptions("startCorner", { "TopLeft", "TopRight", "BottomLeft", "BottomRight" })
end

function UIGridLayoutClass:onCreate()
    self.propertyValues.cellPadding = sm.regui.UDim2.new(0, 5, 0, 5)
    self.propertyValues.cellSize = sm.regui.UDim2.new(0, 100, 0, 100)
    self.propertyValues.fillDirection = "Horizontal"
    self.propertyValues.fillDirectionMaxCells = 0
    self.propertyValues.horizontalAlignment = "Left"
    self.propertyValues.verticalAlignment = "Top"
    self.propertyValues.sortOrder = "LayoutOrder"
    self.propertyValues.startCorner = "TopLeft"
end
