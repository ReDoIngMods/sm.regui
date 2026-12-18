--- Places the children of its parent in a grid of equally sized cells.
local UIGridLayoutClass = sm.regui.instances.defineInstanceClass("ReGui.UIGridLayout", "ReGui.UIComponent")
UIGridLayoutClass.uniqueKind = "UIGridLayout"
UIGridLayoutClass.layoutKind = true

---@property cellPadding           The space between two cells.
---@property cellSize              The size of a cell, relative to the size of the parent.
---@property fillDirection         Whether the grid fills rows (Horizontal) or columns (Vertical) first.
---@property fillDirectionMaxCells The most cells in a row or a column, or 0 for as many as fit.
---@property horizontalAlignment   Where the grid sits horizontally in the parent.
---@property verticalAlignment     Where the grid sits vertically in the parent.
---@property sortOrder             Whether the children are ordered by their layout order or by their name.
---@property startCorner           The corner of the grid where the first child goes.
function UIGridLayoutClass:onInit()
    self:defineProperty("cellPadding",           { "UDim2"   })
    self:defineProperty("cellSize",              { "UDim2"   })
    self:defineProperty("fillDirection",         { "string"  })
    self:defineProperty("fillDirectionMaxCells", { "integer" })
    self:defineProperty("horizontalAlignment",   { "string"  })
    self:defineProperty("verticalAlignment",     { "string"  })
    self:defineProperty("sortOrder",             { "string"  })
    self:defineProperty("startCorner",           { "string"  })

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("horizontalAlignment", { "Left", "Center", "Right" })
    self:setPropertyOptions("verticalAlignment", { "Top", "Center", "Bottom" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
    self:setPropertyOptions("startCorner", { "TopLeft", "TopRight", "BottomLeft", "BottomRight" })
end

---@param self ReGui.UIGridLayout
function UIGridLayoutClass.onCreate(self)
    self.propertyValues.cellPadding = sm.regui.UDim2.new(0, 5, 0, 5)
    self.propertyValues.cellSize = sm.regui.UDim2.new(0, 100, 0, 100)
    self.propertyValues.fillDirection = "Horizontal"
    self.propertyValues.fillDirectionMaxCells = 0
    self.propertyValues.horizontalAlignment = "Left"
    self.propertyValues.verticalAlignment = "Top"
    self.propertyValues.sortOrder = "LayoutOrder"
    self.propertyValues.startCorner = "TopLeft"
end

---@param self ReGui.UIGridLayout
function UIGridLayoutClass.onPlaceChildren(self, items, originX, originY, width, height, placements)
    local cellWidth = self.cellSize.x:resolve(width)
    local cellHeight = self.cellSize.y:resolve(height)

    local gapX = self.cellPadding.x:resolve(width)
    local gapY = self.cellPadding.y:resolve(height)

    local horizontal = self.fillDirection == "Horizontal"
    local count = #items

    local stepX = cellWidth + gapX
    local stepY = cellHeight + gapY

    local perLine = 0
    if horizontal then
        perLine = stepX > 0 and math.floor((width + gapX) / stepX) or count
    else
        perLine = stepY > 0 and math.floor((height + gapY) / stepY) or count
    end
    perLine = math.max(1, perLine)

    local maxCells = self.fillDirectionMaxCells
    if maxCells > 0 then
        perLine = math.min(perLine, maxCells)
    end

    local columns = horizontal and math.min(perLine, count) or math.ceil(count / perLine)
    local rows = horizontal and math.ceil(count / perLine) or math.min(perLine, count)

    local corner = self.startCorner

    local flipX = corner == "TopRight" or corner == "BottomRight"
    local flipY = corner == "BottomLeft" or corner == "BottomRight"

    local blockWidth = columns * cellWidth + math.max(0, columns - 1) * gapX
    local blockHeight = rows * cellHeight + math.max(0, rows - 1) * gapY

    local offsetX = 0
    local offsetY = 0

    if self.horizontalAlignment == "Center" then
        offsetX = (width - blockWidth) / 2
    elseif self.horizontalAlignment == "Right" then
        offsetX = width - blockWidth
    end

    if self.verticalAlignment == "Center" then
        offsetY = (height - blockHeight) / 2
    elseif self.verticalAlignment == "Bottom" then
        offsetY = height - blockHeight
    end

    for index, child in ipairs(items) do
        local line = math.floor((index - 1) / perLine)
        local slot = (index - 1) % perLine

        local column = horizontal and slot or line
        local row = horizontal and line or slot
        if flipX then
            column = columns - 1 - column
        end

        if flipY then
            row = rows - 1 - row
        end

        local marginLeft, marginTop, marginRight, marginBottom = sm.regui.uiLayout.getChildMargin(child, width, height)

        placements[child] = {
            x = originX + offsetX + column * stepX + marginLeft,
            y = originY + offsetY + row    * stepY + marginTop,

            width  = math.max(0, cellWidth  - marginLeft - marginRight ),
            height = math.max(0, cellHeight - marginTop  - marginBottom)
        }
    end
end
