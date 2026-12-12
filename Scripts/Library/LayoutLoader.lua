local instances = sm.regui.instances

local SUPPORTED_VERSION = 3

local converters = {
    UDim = function(value)
        return sm.regui.UDim.new(value.scale, value.offset)
    end,

    UDim2 = function(value)
        local x = value.x or value.width
        local y = value.y or value.height

        return sm.regui.UDim2.new(x.scale, x.offset, y.scale, y.offset)
    end,

    Vector2 = function(value)
        return sm.regui.Vector2.new(value.x, value.y)
    end,

    Color = function(value)
        return sm.color.new(value.r, value.g, value.b, value.a)
    end
}

local function findPropertyDefinition(instanceClass, name)
    while instanceClass do
        local definition = instanceClass.propertyDefinitions[name]
        if definition then
            return definition
        end

        instanceClass = instanceClass.baseClass
    end

    return nil
end

local function convertValue(definition, value)
    if rawtype(value) ~= "table" then
        return value
    end

    for _, typeName in ipairs(definition.types) do
        local converter = converters[typeName]
        if converter then
            return converter(value)
        end
    end

    return value
end

local function getTypeName(layoutType)
    if layoutType:find(".", 1, true) then
        return layoutType
    end

    return "ReGui." .. layoutType
end

local function buildNode(node, parent, path)
    ErrorHandler.checkCondition("createGuiFromLayout", rawtype(node) == "table" and rawtype(node.type) == "string", 1, path .. ": a widget needs a 'type'.", 4)

    local instance = instances.create(getTypeName(node.type))
    local nodePath = path .. "/" .. (node.name or node.type)

    if node.name ~= nil then
        instance.name = node.name
    end

    if node.properties then
        for name, value in pairs(node.properties) do
            local definition = findPropertyDefinition(instance.instanceClass, name)
            ErrorHandler.checkCondition("createGuiFromLayout", definition ~= nil, 1, nodePath .. ": unknown property '" .. name .. "'. JsonGui values belong in 'customProperties'.", 4)

            instance[name] = convertValue(definition, value)
        end
    end

    if node.customProperties then
        for name, value in pairs(node.customProperties) do
            ErrorHandler.checkCondition("createGuiFromLayout", instance.instanceClass.customPropertiesAllowed, 1, nodePath .. ": custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 4)

            instance:setCustomProperty(name, value)
        end
    end

    instance.parent = parent

    if node.children then
        for _, child in ipairs(node.children) do
            buildNode(child, instance, nodePath)
        end
    end

    return instance
end

---Builds a root interface that holds the widgets of a relayout.
---@param layout table The content of a `.relayout` file: `version` and `data`.
---@param source string What the layout came from, for the messages.
---@return ReGui.ReGuiInterface
function sm.regui.createGuiFromLayoutData(layout, source)
    ErrorHandler.checkCondition("createGuiFromLayoutData", rawtype(layout) == "table" and layout.version == SUPPORTED_VERSION, 1, "'" .. source .. "' is not a version " .. SUPPORTED_VERSION .. " layout.", 3)
    ErrorHandler.checkCondition("createGuiFromLayoutData", rawtype(layout.data) == "table", 1, "'" .. source .. "' has no 'data' list.", 3)

    local root = sm.regui.createGui()
    for _, node in ipairs(layout.data) do
        buildNode(node, root, "")
    end

    return root
end

---Reads a `.relayout` file into a root interface that holds its widgets.
---@param path string The path of the file, like `$CONTENT_DATA/Gui/test.relayout`.
---@return ReGui.ReGuiInterface
function sm.regui.createGuiFromLayout(path)
    local success, layout = pcall(sm.json.open, path, true)
    ErrorHandler.checkCondition("createGuiFromLayout", success, 1, "Failed to read '" .. path .. "'.", 3)

    return sm.regui.createGuiFromLayoutData(layout, path)
end

MetaGenerator.defineFunction(sm.regui, {
    name = "createGuiFromLayoutData",
    description = "Builds a root interface from the content of a `.relayout` file (`version` and `data`). Call `render` on it to draw it.\n"
        .. "Throws if the layout is not a version 3 layout, or has a widget with an unknown type or property.",
    parameters = {
        { "layout", "table", "The content of a `.relayout` file." },
        { "source", "string", "What the layout came from, for the messages." }
    },
    returnType = "ReGui.ReGuiInterface"
})

MetaGenerator.defineFunction(sm.regui, {
    name = "createGuiFromLayout",
    description = "Reads a `.relayout` file into a root interface that holds its widgets. Call `render` on it to draw it.\n"
        .. "Throws if the file cannot be read, is not a version 3 layout, or has a widget with an unknown type or property.",
    parameters = {
        { "path", "string", "The path of the file, like `$CONTENT_DATA/Gui/test.relayout`." }
    },
    returnType = "ReGui.ReGuiInterface"
})

print("loaded LayoutLoader")