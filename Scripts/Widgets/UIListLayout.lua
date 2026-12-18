--- Places the children of its parent in a row or a column.
local UIListLayoutClass = sm.regui.instances.defineInstanceClass("ReGui.UIListLayout", "ReGui.UIComponent")
UIListLayoutClass.uniqueKind = "UIListLayout"
UIListLayoutClass.layoutKind = true

---@property fillDirection       Whether the children are placed in a row (Horizontal) or a column (Vertical).
---@property horizontalAlignment Where the children sit horizontally when there is free space.
---@property verticalAlignment   Where the children sit vertically when there is free space.
---@property sortOrder           Whether the children are ordered by their layout order or by their name.
---@property padding             The space between two children.
---@property horizontalFlex      How free horizontal space is shared in a row: Fill grows the children, the Space modes spread them.
---@property verticalFlex        How free vertical space is shared in a column: Fill grows the children, the Space modes spread them.
---@property itemLineAlignment   How the children are aligned across the list. Automatic follows the alignment of the cross axis.
---@property wraps               Whether children that do not fit continue on a new line.
function UIListLayoutClass:onInit()
    self:defineProperty("fillDirection",       { "string" })
    self:defineProperty("horizontalAlignment", { "string" })
    self:defineProperty("verticalAlignment",   { "string" })
    self:defineProperty("sortOrder",           { "string" })
    self:defineProperty("padding",             { "UDim"   })
    self:defineProperty("horizontalFlex",      { "string" })
    self:defineProperty("verticalFlex",        { "string" })
    self:defineProperty("itemLineAlignment",   { "string" })
    self:defineProperty("wraps",               { "boolean" })

    self:setPropertyOptions("fillDirection", { "Horizontal", "Vertical" })
    self:setPropertyOptions("horizontalAlignment", { "Left", "Center", "Right" })
    self:setPropertyOptions("verticalAlignment", { "Top", "Center", "Bottom" })
    self:setPropertyOptions("sortOrder", { "LayoutOrder", "Name" })
    self:setPropertyOptions("horizontalFlex", { "None", "Fill", "SpaceAround", "SpaceBetween", "SpaceEvenly" })
    self:setPropertyOptions("verticalFlex", { "None", "Fill", "SpaceAround", "SpaceBetween", "SpaceEvenly" })
    self:setPropertyOptions("itemLineAlignment", { "Automatic", "Start", "Center", "End", "Stretch" })
end

---@param self ReGui.UIListLayout
function UIListLayoutClass.onCreate(self)
    self.propertyValues.fillDirection = "Vertical"
    self.propertyValues.horizontalAlignment = "Left"
    self.propertyValues.verticalAlignment = "Top"
    self.propertyValues.sortOrder = "LayoutOrder"
    self.propertyValues.padding = sm.regui.UDim.new(0, 0)
    self.propertyValues.horizontalFlex = "None"
    self.propertyValues.verticalFlex = "None"
    self.propertyValues.itemLineAlignment = "Automatic"
    self.propertyValues.wraps = false
end

local ALIGNMENT_TO_LINE = {
    Left = "Start",
    Top = "Start",
    Center = "Center",
    Right = "End",
    Bottom = "End"
}

---@param self ReGui.UIListLayout
function UIListLayoutClass.onPlaceChildren(self, items, originX, originY, width, height, placements)
    local horizontal = self.fillDirection == "Horizontal"

    local mainSize = horizontal and width or height
    local crossSize = horizontal and height or width

    local padding = self.padding:resolve(mainSize)

    local flexAlign = horizontal and self.horizontalFlex or self.verticalFlex

    local mainAlignment = ALIGNMENT_TO_LINE[horizontal and self.horizontalAlignment or self.verticalAlignment]
    local crossAlignment = ALIGNMENT_TO_LINE[horizontal and self.verticalAlignment or self.horizontalAlignment]

    local entries = {}
    for index, child in ipairs(items) do
        local childWidth, childHeight = sm.regui.uiLayout.resolveChildSize(child, width, height)
        local marginLeft, marginTop, marginRight, marginBottom = sm.regui.uiLayout.getChildMargin(child, width, height)

        local marginMain = horizontal and (marginLeft + marginRight) or (marginTop + marginBottom)
        local marginCross = horizontal and (marginTop + marginBottom) or (marginLeft + marginRight)

        local item = sm.regui.uiLayout.getLayoutComponent(child, "ReGui.UIFlexItem") --[[@as ReGui.UIFlexItem|nil]]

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
                entry.grow = 1
                entry.shrink = 1
                entry.base = marginMain
            elseif mode == "Custom" then
                entry.grow = item.growRatio
                entry.shrink = item.shrinkRatio
            end

            entry.lineAlignment = item.itemLineAlignment
        elseif flexAlign == "Fill" then
            entry.grow = 1
            entry.shrink = 1
        end

        entries[index] = entry
    end

    local lines = {}

    local line = {
        entries = {},
        main = 0
    }

    for _, entry in ipairs(entries) do
        local count = #line.entries
        if self.wraps and count > 0 and line.main + padding + entry.base > mainSize then
            lines[#lines + 1] = line
            line = {
                entries = {},
                main = 0
            }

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
                    entry.base = math.max(0, entry.base + free * entry.shrink * entry.base / shrinkTotal)
                end
            end
        end

        local start = 0
        local gap = padding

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
            extent = math.max(extent, entry.naturalCross + entry.marginCross)
        end

        current.extent = extent
    end

    if not self.wraps and lines[1] then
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
                alignment = self.itemLineAlignment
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
                crossLength = math.max(0, current.extent - entry.marginCross)
            end

            local mainLength = math.max(0, entry.base - entry.marginMain)
            local mainCoordinate = position + entry.marginMainStart
            local crossCoordinate = crossStart + offset + entry.marginCrossStart

            if horizontal then
                placements[entry.child] = {
                    x = originX + mainCoordinate,
                    y = originY + crossCoordinate,

                    width = mainLength,
                    height = crossLength
                }
            else
                placements[entry.child] = {
                    x = originX + crossCoordinate,
                    y = originY + mainCoordinate,

                    width = crossLength,
                    height = mainLength
                }
            end

            position = position + entry.base + current.gap
        end

        crossStart = crossStart + current.extent + padding
    end
end
