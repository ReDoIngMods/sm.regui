local UILayout = sm.regui.UILayout

local math_max = math.max

local resolveSize = UILayout.resolveSize
local getMargin = UILayout.getMargin
local getComponent = UILayout.getComponent

local ALIGNMENT_TO_LINE = {
    Left = "Start",
    Top = "Start",
    Center = "Center",
    Right = "End",
    Bottom = "End"
}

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
                placements[entry.child] = {
                    x = x0 + mainCoordinate,
                    y = y0 + crossCoordinate,
                    width = mainLength,
                    height = crossLength
                }
            else
                placements[entry.child] = {
                    x = x0 + crossCoordinate,
                    y = y0 + mainCoordinate,
                    width = crossLength,
                    height = mainLength
                }
            end

            position = position + entry.base + current.gap
        end

        crossStart = crossStart + current.extent + padding
    end
end

UILayout.placers["ReGui.UIListLayout"] = placeList
