local internal = LayoutFormats.internal

local MAX_DEPTH = internal.MAX_DEPTH

local makeUDim2 = internal.makeUDim2
local makeRelayoutWidget = internal.makeRelayoutWidget

---Where a root widget sits on the screen: the point of the screen and of the widget, as fractions.
local ANCHOR_POINTS = {
    ["top left"] = { 0, 0 },
    ["top center"] = { 0.5, 0 },
    ["top right"] = { 1, 0 },
    ["left center"] = { 0, 0.5 },
    ["center"] = { 0.5, 0.5 },
    ["right center"] = { 1, 0.5 },
    ["bottom left"] = { 0, 1 },
    ["bottom center"] = { 0.5, 1 },
    ["bottom right"] = { 1, 1 }
}

local ANCHOR_NAMES = {
    ["0,0"] = "Top Left",
    ["0.5,0"] = "Top Center",
    ["1,0"] = "Top Right",
    ["0,0.5"] = "Left Center",
    ["0.5,0.5"] = "Center",
    ["1,0.5"] = "Right Center",
    ["0,1"] = "Bottom Left",
    ["0.5,1"] = "Bottom Center",
    ["1,1"] = "Bottom Right"
}

---JsonGui keys that become properties of a relayout widget instead of custom properties.
local JSON_GUI_STRUCTURE = {
    x = true,
    y = true,
    width = true,
    height = true,
    Name = true,
    Skin = true,
    Anchor = true,
    Childs = true
}

---@param node table A widget of a JsonGui layout.
---@param isRoot boolean
---@param depth integer
---@return table widget A relayout widget.
function internal.convertJsonGuiWidget(node, isRoot, depth)
    if type(node) ~= "table" then
        error("A widget is not an object.", 0)
    end

    if depth > MAX_DEPTH * 4 then
        error("The widgets are nested too deeply.", 0)
    end

    -- Only the root has an anchor: a point of the screen, and the point of the widget that sits on it.
    local anchorX, anchorY = 0, 0
    if isRoot and type(node.Anchor) == "string" then
        local point = ANCHOR_POINTS[node.Anchor:lower()]
        if point then
            anchorX, anchorY = point[1], point[2]
        end
    end

    local customProperties = {}
    for key, value in pairs(node) do
        if not JSON_GUI_STRUCTURE[key] and not (key == "Type" and value == "Widget") then
            customProperties[key] = value
        end
    end

    local children = {}
    if type(node.Childs) == "table" then
        for index, child in ipairs(node.Childs) do
            children[index] = internal.convertJsonGuiWidget(child, false, depth + 1)
        end
    end

    return makeRelayoutWidget(
        node.Name,
        node.Skin or "",
        makeUDim2(anchorX, node.x or 0, anchorY, node.y or 0),
        makeUDim2(0, node.width or 0, 0, node.height or 0),
        anchorX, anchorY, customProperties, children)
end

---Draws the root widget of a JsonGui file: the one widget of the layout, anchored like the widgets it came from.
---@param rendered table What the root interface draws: a widget as big as the screen that holds the layout.
---@param root ReGui.ReGuiInterface
---@return table layout
function LayoutFormats.toJsonGui(rendered, root)
    local widgets = rendered.Childs
    if type(widgets) ~= "table" or #widgets ~= 1 or #root.childList ~= 1 then
        return rendered
    end

    local widget = widgets[1]
    local instance = root.childList[1]

    -- A widget that sits on a point of the screen with its own matching point keeps the point as its anchor.
    local success, anchorName, offsetX, offsetY = pcall(function()
        local position, anchorPoint = instance.position, instance.anchorPoint
        if position.x.scale ~= anchorPoint.x or position.y.scale ~= anchorPoint.y then
            return nil
        end

        return ANCHOR_NAMES[string.format("%g,%g", anchorPoint.x, anchorPoint.y)], position.x.offset, position.y.offset
    end)

    if success and anchorName then
        widget.Anchor = anchorName
        widget.x = offsetX
        widget.y = offsetY
    else
        widget.Anchor = "Top Left"
    end

    return widget
end

