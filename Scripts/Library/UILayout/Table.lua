local UILayout = sm.regui.UILayout
local internal = UILayout.internal

local math_max = math.max

local resolveSize = UILayout.resolveSize
local getMargin = UILayout.getMargin

local function placeTable(tableLayout, items, x0, y0, width, height, placements)
    local rowMajor = tableLayout.majorAxis == "RowMajor"
    local gapX = tableLayout.padding.x:resolve(width)
    local gapY = tableLayout.padding.y:resolve(height)

    local lines = {}
    local slotCount = 0
    for lineIndex, line in ipairs(items) do
        local cells = internal.getVisualChildren(line, false)
        local footprints = {}
        for slot, cell in ipairs(cells) do
            local cellWidth, cellHeight = resolveSize(cell, width, height)
            local marginLeft, marginTop, marginRight, marginBottom = getMargin(cell, width, height)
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
        slotCount = math_max(slotCount, #cells)
    end

    local columnWidths, rowHeights = {}, {}
    for lineIndex, line in ipairs(lines) do
        for slot, footprint in ipairs(line.footprints) do
            local column = rowMajor and slot or lineIndex
            local row = rowMajor and lineIndex or slot
            columnWidths[column] = math_max(columnWidths[column] or 0, footprint.width)
            rowHeights[row] = math_max(rowHeights[row] or 0, footprint.height)
        end
    end

    local columnCount = rowMajor and slotCount or #lines
    local rowCount = rowMajor and #lines or slotCount

    local function total(sizes, count, gap)
        local sum = gap * math_max(0, count - 1)
        for index = 1, count do
            sum = sum + (sizes[index] or 0)
        end

        return sum
    end

    if tableLayout.fillEmptySpaceColumns and columnCount > 0 then
        local extra = width - total(columnWidths, columnCount, gapX)
        if extra > 0 then
            for index = 1, columnCount do
                columnWidths[index] = (columnWidths[index] or 0) + extra / columnCount
            end
        end
    end

    if tableLayout.fillEmptySpaceRows and rowCount > 0 then
        local extra = height - total(rowHeights, rowCount, gapY)
        if extra > 0 then
            for index = 1, rowCount do
                rowHeights[index] = (rowHeights[index] or 0) + extra / rowCount
            end
        end
    end

    local columnX, rowY = {}, {}
    local cursor = 0
    for index = 1, columnCount do
        columnX[index] = cursor
        cursor = cursor + (columnWidths[index] or 0) + gapX
    end

    cursor = 0
    for index = 1, rowCount do
        rowY[index] = cursor
        cursor = cursor + (rowHeights[index] or 0) + gapY
    end

    local totalWidth = total(columnWidths, columnCount, gapX)
    local totalHeight = total(rowHeights, rowCount, gapY)

    for lineIndex, line in ipairs(lines) do
        if rowMajor then
            placements[line.widget] = {
                x = x0,
                y = y0 + rowY[lineIndex],
                width = totalWidth,
                height = rowHeights[lineIndex] or 0
            }
        else
            placements[line.widget] = {
                x = x0 + columnX[lineIndex],
                y = y0,
                width = columnWidths[lineIndex] or 0,
                height = totalHeight
            }
        end

        for slot, cell in ipairs(line.cells) do
            local footprint = line.footprints[slot]
            local cellX = rowMajor and columnX[slot] or 0
            local cellY = rowMajor and 0 or rowY[slot]
            cell.layoutPlacement = {
                x = cellX + footprint.marginLeft,
                y = cellY + footprint.marginTop,
                width = footprint.naturalWidth,
                height = footprint.naturalHeight
            }
        end
    end
end

UILayout.placers["ReGui.UITableLayout"] = placeTable
