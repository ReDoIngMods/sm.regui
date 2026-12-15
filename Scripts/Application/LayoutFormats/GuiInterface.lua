local internal = LayoutFormats.internal

local MAX_DEPTH = internal.MAX_DEPTH
local VIEW_WIDTH_FALLBACK = internal.VIEW_WIDTH_FALLBACK

local makeUDim2 = internal.makeUDim2
local makeRelayoutWidget = internal.makeRelayoutWidget

---The keys WidgetDOM handles itself. Anything else of a JsonGui widget is a MyGUI property.
local ENGINE_KEYS = {}
for _, key in ipairs({
    "Type", "Skin", "Name", "LayoutRule", "Effects", "ContainerData",
    "x", "y", "width", "height", "Childs",
    "onClick", "onClickData", "onClose", "onOpen",
    "SubLayoutPath", "HorizontalAlign", "VerticalAlign",
    "GridItemSize", "GridScrollOffset", "BottomAnchored",
    "onTextEdit", "onTextEnter", "onPressed", "onReleased", "onDrag",
    "onSliderChanged", "onSliderReleased", "onMouseWheel",
    "PropagateButtonHighlight", "CaptionDisableReplacing",
    "RotatingSkinAngle", "RotatingSkinCenterX", "RotatingSkinCenterY",
    "Popup", "RenderDepth", "Layer", "Cursor", "BlueprintPreview",
    "CropEffect", "InEffectLayer", "NeedScroll",
    "Hotbar", "HotbarSettings", "Anchor", "CroppingWidget", "HeightFromText",
    "DisableOnFocusSound", "OnFocusEffect", "DisableOnClickSound", "OnClickEffect",
    "MaxTextWidth", "MaxTextWidthFontOverride"
}) do
    ENGINE_KEYS[key] = true
end

local function parseNumbers(text)
    local numbers = {}
    for number in tostring(text):gmatch("%S+") do
        numbers[#numbers + 1] = tonumber(number) or 0
    end

    return numbers
end

---@param element table A `Widget` element of a GuiInterface layout, as `reguieditor.xml.parse` returns it.
---@return table widget A relayout widget.
function internal.convertGuiInterfaceWidget(element, depth)
    if depth > MAX_DEPTH * 4 then
        error("The widgets are nested too deeply.", 0)
    end

    local attributes = element.attributes

    -- Fractions of the parent, or pixels; a widget has one of the two.
    local scaleX, scaleY, scaleWidth, scaleHeight = 0, 0, 0, 0
    local offsetX, offsetY, offsetWidth, offsetHeight = 0, 0, 0, 0
    if attributes.position_real then
        local n = parseNumbers(attributes.position_real)
        scaleX, scaleY, scaleWidth, scaleHeight = n[1] or 0, n[2] or 0, n[3] or 0, n[4] or 0
    elseif attributes.position then
        local n = parseNumbers(attributes.position)
        offsetX, offsetY, offsetWidth, offsetHeight = n[1] or 0, n[2] or 0, n[3] or 0, n[4] or 0
    end

    local customProperties = {}
    if attributes.type and attributes.type ~= "Widget" then
        customProperties.Type = attributes.type
    end

    if attributes.style == "Popup" then
        customProperties.Popup = true
    end

    if attributes.layer and attributes.layer ~= "" then
        customProperties.Layer = attributes.layer
    end

    local children = {}
    for _, child in ipairs(element.children) do
        if child.name == "Property" then
            if child.attributes.key then
                customProperties[child.attributes.key] = child.attributes.value or ""
            end
        elseif child.name == "Widget" then
            children[#children + 1] = internal.convertGuiInterfaceWidget(child, depth + 1)
        end
    end

    return makeRelayoutWidget(
        attributes.name,
        attributes.skin or "",
        makeUDim2(scaleX, offsetX, scaleY, offsetY),
        makeUDim2(scaleWidth, offsetWidth, scaleHeight, offsetHeight),
        0, 0, customProperties, children)
end

---Puts the layout a SubLayout widget points at in the place of the widget, at its position.
---@param node table
---@return table node
local function resolveSubLayout(node)
    for _ = 1, MAX_DEPTH + 1 do
        if node.Type ~= "SubLayout" then
            return node
        end

        local path = node.SubLayoutPath
        if type(path) ~= "string" or path == "" then
            error("The SubLayout '" .. tostring(node.Name) .. "' has no SubLayoutPath.", 0)
        end

        local success, loaded = pcall(sm.json.open, path)
        if not success or type(loaded) ~= "table" then
            error("Failed to read the SubLayout '" .. path .. "'.", 0)
        end

        local replacement = {}
        copyTableData(loaded, replacement)

        replacement.x = node.x or 0
        replacement.y = node.y or 0
        node = replacement
    end

    error("SubLayouts are nested deeper than " .. MAX_DEPTH .. " levels.", 0)
end

local function escapeXml(text)
    text = tostring(text)
    text = text:gsub("&", "&amp;")
    text = text:gsub("<", "&lt;")
    text = text:gsub(">", "&gt;")
    text = text:gsub('"', "&quot;")
    return text
end

local function formatNumber(value)
    local text = string.format("%.6f", value)
    text = text:gsub("0+$", "")
    text = text:gsub("%.$", "")
    if text == "" or text == "-0" then
        return "0"
    end

    return text
end

local function formatFraction(value, whole)
    return formatNumber(whole > 0 and value / whole or 0)
end

---@param lines string[]
---@param node table A widget of the layout JsonGui draws.
---@param parentWidth number
---@param parentHeight number
---@param indent string
local function writeGuiInterfaceWidget(lines, node, parentWidth, parentHeight, indent)
    node = resolveSubLayout(node)

    local width, height = node.width or 0, node.height or 0

    local attributes = {
        { "type", node.Type or "Widget" }
    }
    if type(node.Skin) == "string" and node.Skin ~= "" then
        attributes[#attributes + 1] = { "skin", node.Skin }
    end

    if node.Popup == true then
        attributes[#attributes + 1] = { "style", "Popup" }
    end

    if type(node.Layer) == "string" and node.Layer ~= "" then
        attributes[#attributes + 1] = { "layer", node.Layer }
    end

    if type(node.Name) == "string" and node.Name ~= "" then
        attributes[#attributes + 1] = { "name", node.Name }
    end

    attributes[#attributes + 1] = { "position_real", string.format("%s %s %s %s",
        formatFraction(node.x or 0, parentWidth), formatFraction(node.y or 0, parentHeight),
        formatFraction(width, parentWidth), formatFraction(height, parentHeight)) }

    local text = {}
    for _, attribute in ipairs(attributes) do
        text[#text + 1] = attribute[1] .. '="' .. escapeXml(attribute[2]) .. '"'
    end

    local keys = {}
    for key, value in pairs(node) do
        local valueType = type(value)
        if not ENGINE_KEYS[key] and (valueType == "string" or valueType == "number" or valueType == "boolean") then
            keys[#keys + 1] = key
        end
    end

    table.sort(keys)

    local children = type(node.Childs) == "table" and node.Childs or {}
    local opening = indent .. "<Widget " .. table.concat(text, " ")
    if #keys == 0 and #children == 0 then
        lines[#lines + 1] = opening .. " />"
        return
    end

    lines[#lines + 1] = opening .. ">"

    for _, key in ipairs(keys) do
        local value = node[key]
        value = type(value) == "number" and formatNumber(value) or tostring(value)
        lines[#lines + 1] = indent .. '    <Property key="' .. escapeXml(key) .. '" value="' .. escapeXml(value) .. '" />'
    end

    for _, child in ipairs(children) do
        writeGuiInterfaceWidget(lines, child, width, height, indent .. "    ")
    end

    lines[#lines + 1] = indent .. "</Widget>"
end

---Writes what a layout draws as a GuiInterface layout. SubLayouts become the widgets they stand for.
---@param rendered table What the root interface draws.
---@return string xml
function LayoutFormats.toGuiInterface(rendered)
    local lines = { '<?xml version="1.0" encoding="UTF-8" ?>', '<MyGUI type="Layout" version="3.2.0">' }

    local width = rendered.width or VIEW_WIDTH_FALLBACK
    local height = rendered.height or 720
    for _, child in ipairs(rendered.Childs or {}) do
        writeGuiInterfaceWidget(lines, child, width, height, "    ")
    end

    lines[#lines + 1] = "</MyGUI>"
    return table.concat(lines, "\n") .. "\n"
end
