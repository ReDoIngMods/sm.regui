--- Shows one child of its parent at a time, with the others waiting next to it.
local UIPageLayoutClass = sm.regui.instances.defineInstanceClass("ReGui.UIPageLayout", "ReGui.UIComponent")
UIPageLayoutClass.uniqueKind = "UIPageLayout"
UIPageLayoutClass.layoutKind = true

---@property padding       The space between two pages.
---@property currentPage   The name of the page that is shown. The first page is shown when no page has this name.
---@property circular      Whether the last page leads back to the first. Stored only; the editor does not use it.
---@property fillDirection Whether the pages wait next to each other (Horizontal) or above each other (Vertical).
---@property sortOrder     Whether the pages are ordered by their layout order or by their name.
function UIPageLayoutClass:onInit()
    self:defineProperty("padding",       { "UDim"    })
    self:defineProperty("currentPage",   { "string"  })
    self:defineProperty("circular",      { "boolean" })
    self:defineProperty("fillDirection", { "string"  })
    self:defineProperty("sortOrder",     { "string"  })

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
end

---@param self ReGui.UIPageLayout
function UIPageLayoutClass.onCreate(self)
    self.propertyValues.padding = sm.regui.UDim.new(0, 0)
    self.propertyValues.currentPage = ""
    self.propertyValues.circular = false
    self.propertyValues.fillDirection = "Horizontal"
    self.propertyValues.sortOrder = "LayoutOrder"
end

---@param self ReGui.UIPageLayout
function UIPageLayoutClass.onPlaceChildren(self, items, originX, originY, width, height, placements)
    local horizontal = self.fillDirection == "Horizontal"
    local padding = self.padding:resolve(horizontal and width or height)

    local current = 1
    for index, child in ipairs(items) do
        if child.name == self.currentPage then
            current = index
            break
        end
    end

    local sizes = {}
    for index, child in ipairs(items) do
        local childWidth, childHeight = sm.regui.uiLayout.resolveChildSize(child, width, height)
        sizes[index] = {
            width = childWidth,
            height = childHeight
        }
    end

    local mainSizes = {}
    for index, size in ipairs(sizes) do
        mainSizes[index] = horizontal and size.width or size.height
    end

    local contentMain = horizontal and width or height
    local contentCross = horizontal and height or width

    local mainPositions = {}
    mainPositions[current] = (contentMain - (mainSizes[current] or 0)) / 2
    for index = current + 1, #items do
        mainPositions[index] = mainPositions[index - 1] + mainSizes[index - 1] + padding
    end

    for index = current - 1, 1, -1 do
        mainPositions[index] = mainPositions[index + 1] - padding - mainSizes[index]
    end

    for index, child in ipairs(items) do
        local size = sizes[index]

        local crossLength = horizontal and size.height or size.width
        local cross = (contentCross - crossLength) / 2

        local placement = {
            width = size.width,
            height = size.height,

            visible = index == current
        }

        if horizontal then
            placement.x = originX + mainPositions[index]
            placement.y = originY + cross
        else
            placement.x = originX + cross
            placement.y = originY + mainPositions[index]
        end

        placements[child] = placement
    end
end
