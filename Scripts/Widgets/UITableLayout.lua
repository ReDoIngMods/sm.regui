--- Places the children of its parent as rows (or columns) whose own children are the cells of a table.
local UITableLayoutClass = sm.regui.instances.defineInstanceClass("ReGui.UITableLayout", "ReGui.UIComponent")
UITableLayoutClass.uniqueKind = "UITableLayout"
UITableLayoutClass.layoutKind = true

---@property fillEmptySpaceColumns Whether the columns share the width the table does not need.
---@property fillEmptySpaceRows    Whether the rows share the height the table does not need.
---@property majorAxis             Whether the children of the parent are the rows (RowMajor) or the columns (ColumnMajor).
---@property padding               The space between two columns (x) and between two rows (y).
function UITableLayoutClass:onInit()
    self:defineProperty("fillEmptySpaceColumns", { "boolean" })
    self:defineProperty("fillEmptySpaceRows",    { "boolean" })
    self:defineProperty("majorAxis",             { "string"  })
    self:defineProperty("padding",               { "UDim2"   })

    self:setPropertyOptions("majorAxis", { "RowMajor", "ColumnMajor" })
end

---@param self ReGui.UITableLayout
function UITableLayoutClass.onCreate(self)
    self.propertyValues.fillEmptySpaceColumns = false
    self.propertyValues.fillEmptySpaceRows = false
    self.propertyValues.majorAxis = "RowMajor"
    self.propertyValues.padding = sm.regui.UDim2.new(0, 0, 0, 0)
end

---@param self ReGui.UITableLayout
function UITableLayoutClass.onPlaceChildren(self, items, originX, originY, width, height, placements)
    local rowMajor = self.majorAxis == "RowMajor"

    local gapX = self.padding.x:resolve(width)
    local gapY = self.padding.y:resolve(height)

    local lines = {}
    local slotCount = 0
    for lineIndex, line in ipairs(items) do
        local cells = sm.regui.uiLayout.getDrawnChildren(line, false)

        local footprints = {}
        for slot, cell in ipairs(cells) do
            local cellWidth, cellHeight = sm.regui.uiLayout.resolveChildSize(cell, width, height)
            local marginLeft, marginTop, marginRight, marginBottom = sm.regui.uiLayout.getChildMargin(cell, width, height)

            footprints[slot] = {
                width = cellWidth + marginLeft + marginRight,
                height = cellHeight + marginTop + marginBottom,

                marginLeft = marginLeft,
                marginTop = marginTop,

                naturalWidth = cellWidth,
                naturalHeight = cellHeight
            }
        end

        lines[lineIndex] = { widget = line, cells = cells, footprints = footprints }
        slotCount = math.max(slotCount, #cells)
    end

    local columnWidths = {}
    local rowHeights = {}
    for lineIndex, line in ipairs(lines) do
        for slot, footprint in ipairs(line.footprints) do
            local column = rowMajor and slot or lineIndex
            local row = rowMajor and lineIndex or slot

            columnWidths[column] = math.max(columnWidths[column] or 0, footprint.width)
            rowHeights[row] = math.max(rowHeights[row] or 0, footprint.height)
        end
    end

    local columnCount = rowMajor and slotCount or #lines
    local rowCount    = rowMajor and #lines    or slotCount

    local function getTotal(sizes, count, gap)
        local sum = gap * math.max(0, count - 1)
        for index = 1, count do
            sum = sum + (sizes[index] or 0)
        end

        return sum
    end

    if self.fillEmptySpaceColumns and columnCount > 0 then
        local extra = width - getTotal(columnWidths, columnCount, gapX)
        if extra > 0 then
            for index = 1, columnCount do
                columnWidths[index] = (columnWidths[index] or 0) + extra / columnCount
            end
        end
    end

    if self.fillEmptySpaceRows and rowCount > 0 then
        local extra = height - getTotal(rowHeights, rowCount, gapY)
        if extra > 0 then
            for index = 1, rowCount do
                rowHeights[index] = (rowHeights[index] or 0) + extra / rowCount
            end
        end
    end

    local columnX = {}
    do
        local cursor = 0
        for index = 1, columnCount do
            columnX[index] = cursor
            cursor = cursor + (columnWidths[index] or 0) + gapX
        end
    end

    local rowY = {}
    do
        local cursor = 0
        for index = 1, rowCount do
            rowY[index] = cursor
            cursor = cursor + (rowHeights[index] or 0) + gapY
        end
    end

    local totalWidth  = getTotal(columnWidths, columnCount, gapX)
    local totalHeight = getTotal(rowHeights,   rowCount,    gapY)

    for lineIndex, line in ipairs(lines) do
        if rowMajor then
            placements[line.widget] = {
                x = originX,
                y = originY + rowY[lineIndex],

                width = totalWidth,
                height = rowHeights[lineIndex] or 0
            }
        else
            placements[line.widget] = {
                x = originX + columnX[lineIndex],
                y = originY,

                width = columnWidths[lineIndex] or 0,
                height = totalHeight
            }
        end

        for slot, cell in ipairs(line.cells) do
            local footprint = line.footprints[slot]

            local cellX = rowMajor and columnX[slot] or 0
            local cellY = rowMajor and 0             or rowY[slot]

            cell.layoutPlacement = {
                x = cellX + footprint.marginLeft,
                y = cellY + footprint.marginTop,

                width = footprint.naturalWidth,
                height = footprint.naturalHeight
            }
        end
    end
end
