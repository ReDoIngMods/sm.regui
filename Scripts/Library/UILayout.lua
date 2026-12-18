sm.regui.uiLayout = {}

--- Returns the first child of the widget that has the given class, or nil.
---@param widget ReGui.Instance
---@param typeName string
---@return ReGui.Instance?
function sm.regui.uiLayout.getLayoutComponent(widget, typeName)
    for _, child in ipairs(widget.childList) do
        if child.instanceClass.typename == typeName then
            return child
        end
    end

    return nil
end

--- Positions the items with the layout component of the widget, or at their own positions when there is none.
---@param layout ReGui.Instance? The layout component.
---@param items ReGui.Instance[]
---@param originX number
---@param originY number
---@param width number
---@param height number
---@param placements table<ReGui.Instance, table>
function sm.regui.uiLayout.placeChildren(layout, items, originX, originY, width, height, placements)
    if layout then
        layout.instanceClass.onPlaceChildren(layout, items, originX, originY, width, height, placements)
        return
    end

    sm.regui.uiLayout.placeChildrenAbsolute(items, originX, originY, width, height, placements)
end

--- The UI components of a widget, the ones that change its size first.
---@param widget ReGui.Instance
---@return ReGui.Instance[]
function sm.regui.uiLayout.getComponents(widget)
    local components = {}
    for _, child in ipairs(widget.childList) do
        if child.instanceClass.isComponent then
            components[#components + 1] = child
        end
    end

    if #components > 1 then
        table.sort(components, function(left, right)
            return left.instanceClass.resolveOrder < right.instanceClass.resolveOrder
        end)
    end

    return components
end

--- Whether the widget has a list, grid, page or table layout among its children.
---@param widget ReGui.Instance
---@return boolean
function sm.regui.uiLayout.hasLayoutComponent(widget)
    for _, child in ipairs(widget.childList) do
        if child.instanceClass.layoutKind then
            return true
        end
    end

    return false
end

--- The size of the widget before a layout changes it: its size, then what its UI components make of it.
---@param widget ReGui.Instance
---@param containerWidth number
---@param containerHeight number
---@return number width, number height
function sm.regui.uiLayout.resolveChildSize(widget, containerWidth, containerHeight)
    local width, height = (widget --[[@as ReGui.GuiObject]]).size:resolve(containerWidth, containerHeight)

    for _, component in ipairs(sm.regui.uiLayout.getComponents(widget)) do
        width, height = component.instanceClass.onResolveSize(component, width, height)
    end

    return width, height
end

--- The outer spacing of the widget: left, top, right, bottom.
---@param widget ReGui.Instance
---@param containerWidth number
---@param containerHeight number
---@return number left, number top, number right, number bottom
function sm.regui.uiLayout.getChildMargin(widget, containerWidth, containerHeight)
    local left, top, right, bottom = 0, 0, 0, 0
    for _, component in ipairs(sm.regui.uiLayout.getComponents(widget)) do
        local componentLeft, componentTop, componentRight, componentBottom = component.instanceClass.onGetMargin(component, containerWidth, containerHeight)

        left = left + componentLeft
        top = top + componentTop
        right = right + componentRight
        bottom = bottom + componentBottom
    end

    return left, top, right, bottom
end

--- The area inside the padding of the widget: x, y, width, height.
---@param parent ReGui.Instance
---@param width number
---@param height number
---@return number x, number y, number width, number height
function sm.regui.uiLayout.getContentRect(parent, width, height)
    local left, top, right, bottom = 0, 0, 0, 0
    for _, component in ipairs(sm.regui.uiLayout.getComponents(parent)) do
        local componentLeft, componentTop, componentRight, componentBottom = component.instanceClass.onGetPadding(component, width, height)

        left = left + componentLeft
        top = top + componentTop
        right = right + componentRight
        bottom = bottom + componentBottom
    end

    return left, top, math.max(0, width - left - right), math.max(0, height - top - bottom)
end

--- The children that are drawn, in layout order.
---@param parent ReGui.Instance
---@param sortByName boolean? Order by name instead of by layout order.
---@return ReGui.Instance[]
function sm.regui.uiLayout.getDrawnChildren(parent, sortByName)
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

    table.sort(children, function(left, right)
        if sortByName then
            if left.name ~= right.name then
                return left.name < right.name
            end
        elseif left.order ~= right.order then
            return left.order < right.order
        end

        return left.index < right.index
    end)

    for index, entry in ipairs(children) do
        children[index] = entry.child
    end

    return children
end

--- The placer of a widget without a layout: each child at its position and size, inside its margins.
function sm.regui.uiLayout.placeChildrenAbsolute(items, originX, originY, width, height, placements)
    for _, child in ipairs(items) do
        local marginLeft, marginTop, marginRight, marginBottom = sm.regui.uiLayout.getChildMargin(child, width, height)

        local areaWidth = math.max(0, width - marginLeft - marginRight)
        local areaHeight = math.max(0, height - marginTop - marginBottom)

        local childWidth, childHeight = sm.regui.uiLayout.resolveChildSize(child, areaWidth, areaHeight)
        local positionX, positionY = child.position:resolve(areaWidth, areaHeight)

        local anchor = child.anchorPoint

        placements[child] = {
            x = originX + positionX - anchor.x * childWidth  + marginLeft,
            y = originY + positionY - anchor.y * childHeight + marginTop,

            width = childWidth,
            height = childHeight
        }
    end
end

--- Places and renders the drawn children of a widget, honouring its UI components.
---@param parent ReGui.Instance
---@param width number The width of the parent.
---@param height number The height of the parent.
---@return table[] layouts
function sm.regui.uiLayout.renderChildren(parent, width, height)
    local layout = nil
    for _, child in ipairs(parent.childList) do
        if child.instanceClass.layoutKind then
            layout = child
            break
        end
    end

    local originX, originY, contentWidth, contentHeight = sm.regui.uiLayout.getContentRect(parent, width, height)
    local children = sm.regui.uiLayout.getDrawnChildren(parent, layout ~= nil and layout.sortOrder == "Name")

    local pending = {}
    for _, child in ipairs(children) do
        if child.layoutPlacement == nil then
            pending[#pending + 1] = child
        end
    end

    local placements = {}
    sm.regui.uiLayout.placeChildren(layout, pending, originX, originY, contentWidth, contentHeight, placements)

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
