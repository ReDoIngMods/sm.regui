local UIPageLayoutClass = sm.regui.instances.defineClass("ReGui.UIPageLayout", "Shows one child of its parent at a time, with the others waiting next to it.", "ReGui.UIComponent")

UIPageLayoutClass.uniqueKind = "UIPageLayout"
UIPageLayoutClass.layoutKind = true

function UIPageLayoutClass:onInit()
    self:defineProperty("padding",       { "UDim"    }, "The space between two pages.")
    self:defineProperty("currentPage",   { "string"  }, "The name of the page that is shown. The first page is shown when no page has this name.")
    self:defineProperty("circular",      { "boolean" }, "Whether the last page leads back to the first. Stored only; the editor does not use it.")
    self:defineProperty("fillDirection", { "string"  }, "Whether the pages wait next to each other (Horizontal) or above each other (Vertical).")
    self:defineProperty("sortOrder",     { "string"  }, "Whether the pages are ordered by their layout order or by their name.")

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
end

function UIPageLayoutClass:onCreate()
    self.propertyValues.padding = sm.regui.UDim.new(0, 0)
    self.propertyValues.currentPage = ""
    self.propertyValues.circular = false
    self.propertyValues.fillDirection = "Horizontal"
    self.propertyValues.sortOrder = "LayoutOrder"
end
