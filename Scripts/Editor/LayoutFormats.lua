---@diagnostic disable-next-line: lowercase-global
layoutFormats = {}

-- JsonGui --

--- Where a root widget sits on the screen: the point of the screen and of the widget, as fractions.
local ANCHOR_POINTS = {
    ["top left"]     = { 0,   0   },
    ["top center"]   = { 0.5, 0   },
    ["top right"]    = { 1,   0   },

    ["left center"]  = { 0,   0.5 },
    ["center"]       = { 0.5, 0.5 },
    ["right center"] = { 1,   0.5 },

    ["bottom left"]   = { 0,   1 },
    ["bottom center"] = { 0.5, 1 },
    ["bottom right"]  = { 1,   1 }
}

local ANCHOR_NAMES = {
    ["0,0"]   = "Top Left",
    ["0.5,0"] = "Top Center",
    ["1,0"]   = "Top Right",

    ["0,0.5"]   = "Left Center",
    ["0.5,0.5"] = "Center",
    ["1,0.5"]   = "Right Center",

    ["0,1"]   = "Bottom Left",
    ["0.5,1"] = "Bottom Center",
    ["1,1"]   = "Bottom Right"
}

--- JsonGui keys that become properties of a regui widget instead of custom properties.
local JSON_GUI_STRUCTURE = {
    ["x"]     = true, ["y"]      = true, ["width"]  = true, ["height"] = true,
    ["Name"]  = true, ["Skin"]   = true, ["Anchor"] = true, ["Childs"] = true
}

---@param node table A widget of a JsonGui layout.
---@param isRoot boolean
---@return table widget A regui widget.
function layoutFormats.convertJsonGuiWidget(node, isRoot)
    if type(node) ~= "table" then
        error("A widget is not an object.", 0)
    end

    -- Only the root has an anchor: a point of the screen, and the point of the widget that sits on it.
    local anchorX = 0
    local anchorY = 0

    if isRoot and type(node.Anchor) == "string" then
        local point = ANCHOR_POINTS[node.Anchor:lower()]

        if point then
            anchorX = point[1]
            anchorY = point[2]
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
            children[index] = layoutFormats.convertJsonGuiWidget(child, false)
        end
    end

    local position = layoutFormats.makeUDim2(anchorX, node.x or 0, anchorY, node.y or 0)
    local size     = layoutFormats.makeUDim2(0,       node.width or 0, 0,   node.height or 0)

    return layoutFormats.makeReguiWidget(node.Name, node.Skin or "", position, size, anchorX, anchorY, customProperties, children)
end

--- Draws the root widget of a JsonGui file: the one widget of the layout, anchored like the widgets it came from.
---@param rendered table What the root interface draws: a widget as big as the screen that holds the layout.
---@param root ReGui.ReGuiInterface
---@return table layout
function layoutFormats.toJsonGui(rendered, root)
    local widgets = rendered.Childs
    if type(widgets) ~= "table" or #widgets ~= 1 or #root.childList ~= 1 then
        return rendered
    end

    local widget   = widgets[1]
    local instance = root.childList[1] --[[@as ReGui.GuiObject]]

    -- A widget that sits on a point of the screen with its own matching point keeps the point as its anchor.
    local success, anchorName, offsetX, offsetY = pcall(function()
        local position    = instance.position
        local anchorPoint = instance.anchorPoint

        if position.x.scale ~= anchorPoint.x or position.y.scale ~= anchorPoint.y then
            return nil
        end

        local name = ANCHOR_NAMES[string.format("%g,%g", anchorPoint.x, anchorPoint.y)]

        return name, position.x.offset, position.y.offset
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

-- GuiInterface --

--- The keys WidgetDOM handles itself. Anything else of a JsonGui widget is a MyGUI property.
local ENGINE_KEYS = {
    -- Identity and structure
    ["Type"]   = true, ["Skin"]   = true, ["Name"]          = true,
    ["Childs"] = true, ["Anchor"] = true, ["SubLayoutPath"] = true,

    -- Position and size
    ["x"]              = true, ["y"]              = true, ["width"]            = true,
    ["height"]         = true, ["LayoutRule"]     = true, ["HorizontalAlign"]  = true,
    ["VerticalAlign"]  = true, ["GridItemSize"]   = true, ["GridScrollOffset"] = true,
    ["BottomAnchored"] = true, ["HeightFromText"] = true, ["MaxTextWidth"]     = true,

    ["MaxTextWidthFontOverride"] = true,

    -- Events
    ["onClick"]         = true, ["onClickData"]      = true, ["onClose"]      = true,
    ["onOpen"]          = true, ["onTextEdit"]       = true, ["onTextEnter"]  = true,
    ["onPressed"]       = true, ["onReleased"]       = true, ["onDrag"]       = true,
    ["onSliderChanged"] = true, ["onSliderReleased"] = true, ["onMouseWheel"] = true,

    -- Look and effects
    ["Effects"]                 = true, ["ContainerData"]     = true, ["PropagateButtonHighlight"] = true,
    ["CaptionDisableReplacing"] = true, ["RotatingSkinAngle"] = true, ["RotatingSkinCenterX"]      = true,
    ["RotatingSkinCenterY"]     = true, ["RenderDepth"]       = true, ["Layer"]                    = true,
    ["Popup"]                   = true, ["Cursor"]            = true, ["BlueprintPreview"]         = true,
    ["CropEffect"]              = true, ["CroppingWidget"]    = true, ["InEffectLayer"]            = true,
    ["NeedScroll"]              = true, ["Hotbar"]            = true, ["HotbarSettings"]           = true,

    -- Sounds and focus effects
    ["DisableOnFocusSound"] = true,  ["OnFocusEffect"] = true, ["DisableOnClickSound"] = true,
    ["OnClickEffect"]       = true
}

local function parseNumbers(text)
    text = tostring(text)

    local numbers = {}
    for number in text:gmatch("%S+") do
        numbers[#numbers + 1] = tonumber(number) or 0
    end

    return numbers
end

---@param element table A `Widget` element of a GuiInterface layout, as `reguieditor.xml.parse` returns it.
---@return table widget A regui widget.
function layoutFormats.convertGuiInterfaceWidget(element)
    local scaleX,      offsetX      = 0, 0
    local scaleY,      offsetY      = 0, 0

    local scaleWidth,  offsetWidth  = 0, 0
    local scaleHeight, offsetHeight = 0, 0

    local attributes = element.attributes
    if attributes.position_real then
        local numbers = parseNumbers(attributes.position_real)
        scaleX = numbers[1] or 0
        scaleY = numbers[2] or 0

        scaleWidth = numbers[3] or 0
        scaleHeight = numbers[4] or 0
    elseif attributes.position then
        local numbers = parseNumbers(attributes.position)
        offsetX = numbers[1] or 0
        offsetY = numbers[2] or 0

        offsetWidth  = numbers[3] or 0
        offsetHeight = numbers[4] or 0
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
            children[#children + 1] = layoutFormats.convertGuiInterfaceWidget(child)
        end
    end

    local position = layoutFormats.makeUDim2(scaleX,     offsetX,     scaleY,      offsetY     )
    local size     = layoutFormats.makeUDim2(scaleWidth, offsetWidth, scaleHeight, offsetHeight)

    return layoutFormats.makeReguiWidget(attributes.name,  attributes.skin or "", position, size, 0, 0, customProperties, children)
end

--- Puts the layout a SubLayout widget points at in the place of the widget, at its position.
--- The nesting has no limit, but a layout that ends up holding itself is an error.
---@param node table
---@param ancestors table? The SubLayouts the widget is inside of, as a chain of `{ path, parent }`.
---@return table node
---@return table? ancestors The chain with the SubLayouts this opened added.
local function resolveSubLayout(node, ancestors)
    while true do
        if node.Type ~= "SubLayout" then
            return node, ancestors
        end

        local path = node.SubLayoutPath
        if type(path) ~= "string" or path == "" then
            error("The SubLayout '" .. tostring(node.Name) .. "' has no SubLayoutPath.", 0)
        end

        local ancestor = ancestors
        while ancestor do
            if ancestor.path == path then
                error("The SubLayout '" .. path .. "' holds itself.", 0)
            end

            ancestor = ancestor.parent
        end

        ancestors = { path = path, parent = ancestors }

        local success, loaded = pcall(sm.json.open, path)
        if not success or type(loaded) ~= "table" then
            error("Failed to read the SubLayout '" .. path .. "'.", 0)
        end

        local replacement = {}
        copyTableData(loaded, replacement)

        replacement.x = node.x or 0
        replacement.y = node.y or 0
        replacement.width = node.width or 0

        node = replacement
    end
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
---@param ancestors table? The SubLayouts the widget is inside of.
local function writeGuiInterfaceWidget(lines, node, parentWidth, parentHeight, indent, ancestors)
    node, ancestors = resolveSubLayout(node, ancestors)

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

    attributes[#attributes + 1] = {
        "position_real",

        string.format("%s %s %s %s",
            formatFraction(node.x or 0, parentWidth),
            formatFraction(node.y or 0, parentHeight),

            formatFraction(width, parentWidth),
            formatFraction(height, parentHeight)
        )
    }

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
        writeGuiInterfaceWidget(lines, child, width, height, indent .. "    ", ancestors)
    end

    lines[#lines + 1] = indent .. "</Widget>"
end

--- Writes what a layout draws as a GuiInterface layout. SubLayouts become the widgets they stand for.
---@param rendered table What the root interface draws.
---@return string xml
function layoutFormats.toGuiInterface(rendered)
    local lines = {
        '<?xml version="1.0" encoding="UTF-8" ?>', '<MyGUI type="Layout" version="3.4.2">'
    }

    local width = rendered.width or 1280
    local height = rendered.height or 720
    for _, child in ipairs(rendered.Childs or {}) do
        writeGuiInterfaceWidget(lines, child, width, height, "    ")
    end

    lines[#lines + 1] = "</MyGUI>"

    return table.concat(lines, "\n") .. "\n"
end

--- Tells the format of a layout from what it holds, not from its extension: GuiInterface is XML, a regui is JSON with `version` and `data`, and any other JSON object is a JsonGui widget.
---@param text string The content of the file.
---@return "regui"|"jsongui"|"guiinterface"? format Nil if the content is none of them.
---@return table? document The parsed JSON, for the JSON formats.
function layoutFormats.detectLayoutFormat(text)
    local firstCharacter = text:match("^%s*(.)")
    if firstCharacter == "<" then
        return "guiinterface"
    end

    if firstCharacter ~= "{" then
        return nil
    end

    local success, document = pcall(sm.json.parseJsonString, text)
    if not success or type(document) ~= "table" then
        return nil
    end

    if document.version ~= nil and document.data ~= nil then
        return "regui", document
    end

    return "jsongui", document
end

function layoutFormats.makeUDim2(scaleX, offsetX, scaleY, offsetY)
    return {
        x = {
            scale = scaleX,
            offset = offsetX
        },
        y = {
            scale = scaleY,
            offset = offsetY
        }
    }
end

function layoutFormats.makeReguiWidget(name, skin, position, size, anchorX, anchorY, customProperties, children)
    local widget = {
        type = "Frame",
        properties = {
            position = position,
            size = size,
            anchorPoint = {
                x = anchorX,
                y = anchorY
             },
            skin = skin
        }
    }

    if name ~= nil and name ~= "" then
        widget.name = name
    end

    if next(customProperties) then
        widget.customProperties = customProperties
    end

    if children and #children > 0 then
        widget.children = children
    end

    return widget
end

--- Reads a layout file of any format.
---@param path string
---@return table layout The `.regui` content: `version` and `data`.
function layoutFormats.readAsRegui(path)
    local text = reguieditor.fs.readText(path)
    local format, document = layoutFormats.detectLayoutFormat(text)

    if format == nil then
        error("'" .. path .. "' is not a regui, a JsonGui layout or a GuiInterface layout.", 0)
    end

    ---@cast document table

    if format == "jsongui" then
        if document.Type == nil and document.Childs == nil then
            error("'" .. path .. "' is not a JsonGui layout.", 0)
        end

        return {
            version = 3,
            data = {
                layoutFormats.convertJsonGuiWidget(document, true)
            }
        }
    end

    if format == "guiinterface" then
        local root = reguieditor.xml.parse(text)
        if root.name ~= "MyGUI" then
            error("'" .. path .. "' is not a GuiInterface layout.", 0)
        end

        local data = {}
        for _, element in ipairs(root.children) do
            if element.name == "Widget" then
                data[#data + 1] = layoutFormats.convertGuiInterfaceWidget(element)
            end
        end

        if #data == 0 then
            error("'" .. path .. "' has no widgets.", 0)
        end

        return {
            version = 3,
            data = data
        }
    end

    return document
end

