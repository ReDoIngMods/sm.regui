local UILayout = {}
sm.regui.UILayout = UILayout

local math_max = math.max
local math_min = math.min
local math_floor = math.floor
local math_ceil = math.ceil

UILayout.internal = {}
UILayout.placers = {}

local internal = UILayout.internal

local function clamp(value, minimum, maximum)
    return math_max(minimum, math_min(maximum, value))
end

internal.clamp = clamp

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
function internal.getVisualChildren(parent, sortByName)
    local children = {}
    for index, child in ipairs(parent.childList) do
        if not child.instanceClass.isComponent then
            children[#children + 1] = {
                child = child,
                index = index,
                order = child.propertyValues.layoutOrder or 0,
                name = child.name
            }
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

local getVisualChildren = internal.getVisualChildren

local function findLayout(parent)
    for _, child in ipairs(parent.childList) do
        if child.instanceClass.layoutKind then
            return child
        end
    end

    return nil
end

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

dofile("$CONTENT_DATA/Scripts/Library/UILayout/List.lua")
dofile("$CONTENT_DATA/Scripts/Library/UILayout/Grid.lua")
dofile("$CONTENT_DATA/Scripts/Library/UILayout/Pages.lua")
dofile("$CONTENT_DATA/Scripts/Library/UILayout/Table.lua")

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
    local placer = layout and UILayout.placers[layout.instanceClass.typename] or placeAbsolute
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
