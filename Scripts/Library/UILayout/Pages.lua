local UILayout = sm.regui.UILayout

local resolveSize = UILayout.resolveSize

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
        local placement = {
            width = size.width,
            height = size.height,
            visible = index == current
        }
        if horizontal then
            placement.x, placement.y = x0 + mainPositions[index], y0 + cross
        else
            placement.x, placement.y = x0 + cross, y0 + mainPositions[index]
        end

        placements[child] = placement
    end
end

UILayout.placers["ReGui.UIPageLayout"] = placePages
