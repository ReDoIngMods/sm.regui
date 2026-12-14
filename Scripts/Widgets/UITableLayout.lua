local UITableLayoutClass = sm.regui.instances.defineClass("ReGui.UITableLayout", "Places the children of its parent as rows (or columns) whose own children are the cells of a table.", "ReGui.UIComponent")

UITableLayoutClass.uniqueKind = "UITableLayout"
UITableLayoutClass.layoutKind = true

function UITableLayoutClass:onInit()
    self:defineProperty("fillEmptySpaceColumns", { "boolean" }, "Whether the columns share the width the table does not need.")
    self:defineProperty("fillEmptySpaceRows",    { "boolean" }, "Whether the rows share the height the table does not need.")
    self:defineProperty("majorAxis",             { "string"  }, "Whether the children of the parent are the rows (RowMajor) or the columns (ColumnMajor).")
    self:defineProperty("padding",               { "UDim2"   }, "The space between two columns (x) and between two rows (y).")

    self:setPropertyOptions("majorAxis", { "RowMajor", "ColumnMajor" })
end

function UITableLayoutClass:onCreate()
    self.propertyValues.fillEmptySpaceColumns = false
    self.propertyValues.fillEmptySpaceRows = false
    self.propertyValues.majorAxis = "RowMajor"
    self.propertyValues.padding = sm.regui.UDim2.new(0, 0, 0, 0)
end
