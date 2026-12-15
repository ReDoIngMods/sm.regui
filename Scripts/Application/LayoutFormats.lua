---Reads and writes the layout formats the editor knows: `.relayout`, a JsonGui `.gui` and a GuiInterface `.layout`.
---The relayout is the one the editor works with; the other two are converted when they are opened and when they are saved.
LayoutFormats = {}

local RELAYOUT_VERSION = 3
local MAX_DEPTH = 16
local VIEW_WIDTH_FALLBACK = 1280

LayoutFormats.internal = {
    RELAYOUT_VERSION = RELAYOUT_VERSION,
    MAX_DEPTH = MAX_DEPTH,
    VIEW_WIDTH_FALLBACK = VIEW_WIDTH_FALLBACK
}

local internal = LayoutFormats.internal

---@param path string
---@return "relayout"|"jsongui"|"guiinterface"
function LayoutFormats.getFormat(path)
    local extension = path:lower():match("%.(%w+)$")
    if extension == "gui" then
        return "jsongui"
    elseif extension == "layout" then
        return "guiinterface"
    end

    return "relayout"
end

function internal.makeUDim2(scaleX, offsetX, scaleY, offsetY)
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

function internal.makeRelayoutWidget(name, skin, position, size, anchorX, anchorY, customProperties, children)
    local widget = {
        type = "Frame",
        properties = {
            position = position,
            size = size,
            anchorPoint = { x = anchorX, y = anchorY },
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

dofile("$CONTENT_DATA/Scripts/Application/LayoutFormats/JsonGui.lua")
dofile("$CONTENT_DATA/Scripts/Application/LayoutFormats/GuiInterface.lua")

---Reads a layout file of any format.
---@param path string
---@return table layout The `.relayout` content: `version` and `data`.
function LayoutFormats.readAsRelayout(path)
    local format = LayoutFormats.getFormat(path)

    if format == "jsongui" then
        local success, document = pcall(sm.json.open, path)
        if not success or type(document) ~= "table" or document.Type == nil and document.Childs == nil then
            error("'" .. path .. "' is not a JsonGui layout.", 0)
        end

        return {
            version = RELAYOUT_VERSION,
            data = { internal.convertJsonGuiWidget(document, true, 0) }
        }
    end

    if format == "guiinterface" then
        local root = reguieditor.xml.parse(reguieditor.fs.readText(path))
        if root.name ~= "MyGUI" then
            error("'" .. path .. "' is not a GuiInterface layout.", 0)
        end

        local data = {}
        for _, element in ipairs(root.children) do
            if element.name == "Widget" then
                data[#data + 1] = internal.convertGuiInterfaceWidget(element, 0)
            end
        end

        if #data == 0 then
            error("'" .. path .. "' has no widgets.", 0)
        end

        return {
            version = RELAYOUT_VERSION,
            data = data
        }
    end

    return sm.json.open(path, true)
end

