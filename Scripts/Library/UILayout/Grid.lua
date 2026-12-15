local UILayout = sm.regui.UILayout

local math_max = math.max
local math_min = math.min
local math_floor = math.floor
local math_ceil = math.ceil

local resolveSize = UILayout.resolveSize
local getMargin = UILayout.getMargin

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

UILayout.placers["ReGui.UIGridLayout"] = placeGrid
