local UILayout = {}
sm.regui.UILayout = UILayout

local math_max = math.max
local math_min = math.min
local math_floor = math.floor
local math_ceil = math.ceil

local function clamp(value, minimum, maximum)
    return math_max(minimum, math_min(maximum, value))
end

---Returns the first child of the widget that has the given class, or nil.
---@param widget ReGui.Instance
---@param typeName string
---@return ReGui.Instance?
function UILayout.getComponent(widget, typeName)
    for _, child in ipairs(widget.childList) do
        if child.instanceClass.typename == typeName then
            return child
        end
    end

    return nil
end

local getComponent = UILayout.getComponent

---Whether the widget has a list, grid, page or table layout among its children.
function UILayout.hasLayoutComponent(widget)
    for _, child in ipairs(widget.childList) do
        if child.instanceClass.layoutKind then
            return true
        end
    end

    return false
end

---The size of the widget before a layout changes it: its size, then the aspect ratio, then the size limits.
function UILayout.resolveSize(widget, containerWidth, containerHeight)
    local width, height = widget.size:resolve(containerWidth, containerHeight)

    local aspect = getComponent(widget, "ReGui.UIAspectRatioConstraint")
    if aspect and width > 0 and height > 0 then
        local ratio = math_max(aspect.aspectRatio, 0.0001)
        if aspect.aspectType == "FitWithinMaxSize" then
            if width / height > ratio then
                width = height * ratio
            else
                height = width / ratio
            end
        elseif aspect.dominantAxis == "Width" then
            height = width / ratio
        else
            width = height * ratio
        end
    end

    local limits = getComponent(widget, "ReGui.UISizeConstraint")
    if limits then
        width = clamp(width, limits.minSize.x, limits.maxSize.x)
        height = clamp(height, limits.minSize.y, limits.maxSize.y)
    end

    return width, height
end

local resolveSize = UILayout.resolveSize

---The outer spacing of the widget: left, top, right, bottom.
function UILayout.getMargin(widget, containerWidth, containerHeight)
    local margin = getComponent(widget, "ReGui.UIMargin")
    if not margin then
        return 0, 0, 0, 0
    end

    return margin.marginLeft:resolve(containerWidth), margin.marginTop:resolve(containerHeight),
        margin.marginRight:resolve(containerWidth), margin.marginBottom:resolve(containerHeight)
end

local getMargin = UILayout.getMargin

---The area inside the padding of the widget: x, y, width, height.
function UILayout.getContentRect(parent, width, height)
    local padding = getComponent(parent, "ReGui.UIPadding")
    if not padding then
        return 0, 0, width, height
    end

    local left = padding.paddingLeft:resolve(width)
    local top = padding.paddingTop:resolve(height)
    local right = padding.paddingRight:resolve(width)
    local bottom = padding.paddingBottom:resolve(height)

    return left, top, math_max(0, width - left - right), math_max(0, height - top - bottom)
end

---The children that are drawn, in layout order.
local function getVisualChildren(parent, sortByName)
    local children = {}
    for index, child in ipairs(parent.childList) do
        if not child.instanceClass.isComponent then
            children[#children + 1] = { child = child, index = index, order = child.propertyValues.layoutOrder or 0, name = child.name }
        end
    end

    table.sort(children, function(a, b)
        if sortByName then
            if a.name ~= b.name then
                return a.name < b.name
            end
        elseif a.order ~= b.order then
            return a.order < b.order
        end

        return a.index < b.index
    end)

    for index, entry in ipairs(children) do
        children[index] = entry.child
    end

    return children
end

local function findLayout(parent)
    for _, child in ipairs(parent.childList) do
        if child.instanceClass.layoutKind then
            return child
        end
    end

    return nil
end

local ALIGNMENT_TO_LINE = { Left = "Start", Top = "Start", Center = "Center", Right = "End", Bottom = "End" }

local function placeAbsolute(items, x0, y0, width, height, placements)
    for _, child in ipairs(items) do
        -- The margins on all four sides shrink the area the widget is sized and positioned in: a widget that fills its parent stops short of the right and bottom edge, and one kept at an edge stays clear of it.
        local marginLeft, marginTop, marginRight, marginBottom = getMargin(child, width, height)
        local areaWidth = math_max(0, width - marginLeft - marginRight)
        local areaHeight = math_max(0, height - marginTop - marginBottom)
        local childWidth, childHeight = resolveSize(child, areaWidth, areaHeight)
        local positionX, positionY = child.position:resolve(areaWidth, areaHeight)
        local anchor = child.anchorPoint

        placements[child] = {
            x = x0 + positionX - anchor.x * childWidth + marginLeft,
            y = y0 + positionY - anchor.y * childHeight + marginTop,
            width = childWidth,
            height = childHeight
        }
    end
end

local function placeList(list, items, x0, y0, width, height, placements)
    local horizontal = list.fillDirection == "Horizontal"
    local mainSize = horizontal and width or height
    local crossSize = horizontal and height or width
    local padding = list.padding:resolve(mainSize)
    local flexAlign = horizontal and list.horizontalFlex or list.verticalFlex
    local mainAlignment = ALIGNMENT_TO_LINE[horizontal and list.horizontalAlignment or list.verticalAlignment]
    local crossAlignment = ALIGNMENT_TO_LINE[horizontal and list.verticalAlignment or list.horizontalAlignment]

    local entries = {}
    for index, child in ipairs(items) do
        local childWidth, childHeight = resolveSize(child, width, height)
        local marginLeft, marginTop, marginRight, marginBottom = getMargin(child, width, height)
        local marginMain = horizontal and (marginLeft + marginRight) or (marginTop + marginBottom)
        local marginCross = horizontal and (marginTop + marginBottom) or (marginLeft + marginRight)
        local item = getComponent(child, "ReGui.UIFlexItem")

        local entry = {
            child = child,
            marginMain = marginMain,
            marginCross = marginCross,
            marginMainStart = horizontal and marginLeft or marginTop,
            marginCrossStart = horizontal and marginTop or marginLeft,
            naturalCross = horizontal and childHeight or childWidth,
            base = (horizontal and childWidth or childHeight) + marginMain,
            grow = 0,
            shrink = 0,
            lineAlignment = "Automatic"
        }

        if item then
            local mode = item.flexMode
            if mode == "Grow" then
                entry.grow = 1
            elseif mode == "Shrink" then
                entry.shrink = 1
            elseif mode == "Fill" then
                entry.grow, entry.shrink = 1, 1
                entry.base = marginMain
            elseif mode == "Custom" then
                entry.grow, entry.shrink = item.growRatio, item.shrinkRatio
            end

            entry.lineAlignment = item.itemLineAlignment
        elseif flexAlign == "Fill" then
            entry.grow, entry.shrink = 1, 1
        end

        entries[index] = entry
    end

    local lines = {}
    local line = { entries = {}, main = 0 }
    for _, entry in ipairs(entries) do
        local count = #line.entries
        if list.wraps and count > 0 and line.main + padding + entry.base > mainSize then
            lines[#lines + 1] = line
            line = { entries = {}, main = 0 }
            count = 0
        end

        line.main = line.main + (count > 0 and padding or 0) + entry.base
        line.entries[count + 1] = entry
    end

    if #line.entries > 0 then
        lines[#lines + 1] = line
    end

    for _, current in ipairs(lines) do
        local count = #current.entries
        local sum = padding * (count - 1)
        for _, entry in ipairs(current.entries) do
            sum = sum + entry.base
        end

        local free = mainSize - sum
        local left = 0
        if free > 0 then
            local growTotal = 0
            for _, entry in ipairs(current.entries) do
                growTotal = growTotal + entry.grow
            end

            if growTotal > 0 then
                for _, entry in ipairs(current.entries) do
                    entry.base = entry.base + free * entry.grow / growTotal
                end
            else
                left = free
            end
        elseif free < 0 then
            local shrinkTotal = 0
            for _, entry in ipairs(current.entries) do
                shrinkTotal = shrinkTotal + entry.shrink * entry.base
            end

            if shrinkTotal > 0 then
                for _, entry in ipairs(current.entries) do
                    entry.base = math_max(0, entry.base + free * entry.shrink * entry.base / shrinkTotal)
                end
            end
        end

        local start, gap = 0, padding
        if flexAlign == "SpaceBetween" then
            gap = padding + (count > 1 and left / (count - 1) or 0)
        elseif flexAlign == "SpaceAround" then
            gap = padding + left / count
            start = left / count / 2
        elseif flexAlign == "SpaceEvenly" then
            gap = padding + left / (count + 1)
            start = left / (count + 1)
        elseif mainAlignment == "Center" then
            start = left / 2
        elseif mainAlignment == "End" then
            start = left
        end

        current.start = start
        current.gap = gap

        local extent = 0
        for _, entry in ipairs(current.entries) do
            extent = math_max(extent, entry.naturalCross + entry.marginCross)
        end

        current.extent = extent
    end

    if not list.wraps and lines[1] then
        lines[1].extent = crossSize
    end

    local total = padding * (#lines - 1)
    for _, current in ipairs(lines) do
        total = total + current.extent
    end

    local crossStart = 0
    if crossAlignment == "Center" then
        crossStart = (crossSize - total) / 2
    elseif crossAlignment == "End" then
        crossStart = crossSize - total
    end

    for _, current in ipairs(lines) do
        local position = current.start
        for _, entry in ipairs(current.entries) do
            local alignment = entry.lineAlignment
            if alignment == "Automatic" then
                alignment = list.itemLineAlignment
            end

            if alignment == "Automatic" then
                alignment = crossAlignment
            end

            local footprint = entry.naturalCross + entry.marginCross
            local offset = 0
            local crossLength = entry.naturalCross
            if alignment == "Center" then
                offset = (current.extent - footprint) / 2
            elseif alignment == "End" then
                offset = current.extent - footprint
            elseif alignment == "Stretch" then
                crossLength = math_max(0, current.extent - entry.marginCross)
            end

            local mainLength = math_max(0, entry.base - entry.marginMain)
            local mainCoordinate = position + entry.marginMainStart
            local crossCoordinate = crossStart + offset + entry.marginCrossStart

            if horizontal then
                placements[entry.child] = { x = x0 + mainCoordinate, y = y0 + crossCoordinate, width = mainLength, height = crossLength }
            else
                placements[entry.child] = { x = x0 + crossCoordinate, y = y0 + mainCoordinate, width = crossLength, height = mainLength }
            end

            position = position + entry.base + current.gap
        end

        crossStart = crossStart + current.extent + padding
    end
end

local function placeGrid(grid, items, x0, y0, width, height, placements)
    local cellWidth = grid.cellSize.x:resolve(width)
    local cellHeight = grid.cellSize.y:resolve(height)
    local gapX = grid.cellPadding.x:resolve(width)
    local gapY = grid.cellPadding.y:resolve(height)
    local horizontal = grid.fillDirection == "Horizontal"
    local count = #items

    local stepX = cellWidth + gapX
    local stepY = cellHeight + gapY
    local perLine
    if horizontal then
        perLine = stepX > 0 and math_floor((width + gapX) / stepX) or count
    else
        perLine = stepY > 0 and math_floor((height + gapY) / stepY) or count
    end

    perLine = math_max(1, perLine)
    local maxCells = grid.fillDirectionMaxCells
    if maxCells > 0 then
        perLine = math_min(perLine, maxCells)
    end

    local columns = horizontal and math_min(perLine, count) or math_ceil(count / perLine)
    local rows = horizontal and math_ceil(count / perLine) or math_min(perLine, count)
    local corner = grid.startCorner
    local flipX = corner == "TopRight" or corner == "BottomRight"
    local flipY = corner == "BottomLeft" or corner == "BottomRight"

    local blockWidth = columns * cellWidth + math_max(0, columns - 1) * gapX
    local blockHeight = rows * cellHeight + math_max(0, rows - 1) * gapY
    local offsetX, offsetY = 0, 0
    if grid.horizontalAlignment == "Center" then
        offsetX = (width - blockWidth) / 2
    elseif grid.horizontalAlignment == "Right" then
        offsetX = width - blockWidth
    end

    if grid.verticalAlignment == "Center" then
        offsetY = (height - blockHeight) / 2
    elseif grid.verticalAlignment == "Bottom" then
        offsetY = height - blockHeight
    end

    for index, child in ipairs(items) do
        local line = math_floor((index - 1) / perLine)
        local slot = (index - 1) % perLine
        local column = horizontal and slot or line
        local row = horizontal and line or slot
        if flipX then
            column = columns - 1 - column
        end

        if flipY then
            row = rows - 1 - row
        end

        local marginLeft, marginTop, marginRight, marginBottom = getMargin(child, width, height)
        placements[child] = {
            x = x0 + offsetX + column * stepX + marginLeft,
            y = y0 + offsetY + row * stepY + marginTop,
            width = math_max(0, cellWidth - marginLeft - marginRight),
            height = math_max(0, cellHeight - marginTop - marginBottom)
        }
    end
end

local function placePages(pager, items, x0, y0, width, height, placements)
    local horizontal = pager.fillDirection == "Horizontal"
    local padding = pager.padding:resolve(horizontal and width or height)

    local current = 1
    for index, child in ipairs(items) do
        if child.name == pager.currentPage then
            current = index
            break
        end
    end

    local sizes = {}
    for index, child in ipairs(items) do
        local childWidth, childHeight = resolveSize(child, width, height)
        sizes[index] = { width = childWidth, height = childHeight }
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
        local placement = { width = size.width, height = size.height, visible = index == current }
        if horizontal then
            placement.x, placement.y = x0 + mainPositions[index], y0 + cross
        else
            placement.x, placement.y = x0 + cross, y0 + mainPositions[index]
        end

        placements[child] = placement
    end
end

local function placeTable(tableLayout, items, x0, y0, width, height, placements)
    local rowMajor = tableLayout.majorAxis == "RowMajor"
    local gapX = tableLayout.padding.x:resolve(width)
    local gapY = tableLayout.padding.y:resolve(height)

    local lines = {}
    local slotCount = 0
    for lineIndex, line in ipairs(items) do
        local cells = getVisualChildren(line, false)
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
            placements[line.widget] = { x = x0, y = y0 + rowY[lineIndex], width = totalWidth, height = rowHeights[lineIndex] or 0 }
        else
            placements[line.widget] = { x = x0 + columnX[lineIndex], y = y0, width = columnWidths[lineIndex] or 0, height = totalHeight }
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

local PLACERS = {
    ["ReGui.UIListLayout"] = placeList,
    ["ReGui.UIGridLayout"] = placeGrid,
    ["ReGui.UIPageLayout"] = placePages,
    ["ReGui.UITableLayout"] = placeTable
}

---Places and renders the drawn children of a widget, honouring its UI components.
---@param parent ReGui.Instance
---@param width number The width of the parent.
---@param height number The height of the parent.
---@return table[] layouts
function UILayout.renderChildren(parent, width, height)
    local layout = findLayout(parent)
    local x0, y0, contentWidth, contentHeight = UILayout.getContentRect(parent, width, height)
    local children = getVisualChildren(parent, layout ~= nil and layout.sortOrder == "Name")

    local pending = {}
    for _, child in ipairs(children) do
        if child.layoutPlacement == nil then
            pending[#pending + 1] = child
        end
    end

    local placements = {}
    local placer = layout and PLACERS[layout.instanceClass.typename] or placeAbsolute
    if layout then
        placer(layout, pending, x0, y0, contentWidth, contentHeight, placements)
    else
        placer(pending, x0, y0, contentWidth, contentHeight, placements)
    end

    local layouts = {}
    for _, child in ipairs(children) do
        if child.layoutPlacement == nil then
            child.layoutPlacement = placements[child]
        end

        local rendered = child.instanceClass.onRender(child, contentWidth, contentHeight, false)
        if rendered then
            layouts[#layouts + 1] = rendered
        end
    end

    return layouts
end
