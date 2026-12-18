local function getTypeName(layoutType)
    if layoutType:find(".", 1, true) then
        return layoutType
    else
        return "ReGui." .. layoutType
    end
end

local function buildNode(node, parent, path)
    sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayout", rawtype(node) == "table" and rawtype(node.type) == "string", 1, path .. ": a widget needs a 'type'.", 4)

    local instance = sm.regui.instances.createInstance(getTypeName(node.type))
    local nodePath = path .. "/" .. (node.name or node.type)

    if node.name ~= nil then
        instance.name = node.name
    end

    if node.properties then
        for name, value in pairs(node.properties) do
            local definition = sm.regui.propertyValues.findPropertyDefinition(instance.instanceClass, name)
            sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayout", definition ~= nil, 1, nodePath .. ": unknown property '" .. name .. "'. JsonGui values belong in 'customProperties'.", 4)
            ---@cast definition table

            instance[name] = sm.regui.propertyValues.decodePropertyValue(definition.types, value)
        end
    end

    if node.customProperties then
        for name, value in pairs(node.customProperties) do
            sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayout", instance.instanceClass.customPropertiesAllowed, 1, nodePath .. ": custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 4)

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

--- Builds a root interface that holds the widgets of a regui.
---@param layout table The content of a `.regui` file: `version` and `data`.
---@param source string What the layout came from, for the messages.
---@return ReGui.ReGuiInterface
function sm.regui.createGuiFromLayoutData(layout, source)
    sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayoutData", rawtype(layout) == "table" and layout.version == 3, 1, "'" .. source .. "' is not a version " .. 3 .. " layout.", 3)
    sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayoutData", rawtype(layout.data) == "table", 1, "'" .. source .. "' has no 'data' list.", 3)

    local root = sm.regui.createGui()
    for _, node in ipairs(layout.data) do
        buildNode(node, root, "")
    end

    return root
end

--- Reads a `.regui` file into a root interface that holds its widgets.
---@param path string The path of the file, like `$CONTENT_DATA/Gui/test.regui`.
---@return ReGui.ReGuiInterface
function sm.regui.createGuiFromLayout(path)
    local success, layout = pcall(sm.json.open, path, true)
    sm.regui.errorHandler.checkArgumentCondition("createGuiFromLayout", success, 1, "Failed to read '" .. path .. "'.", 3)

    return sm.regui.createGuiFromLayoutData(layout, path)
end

--- Builds a root interface from the content of a `.regui` file (`version` and `data`). Call `render` on it to draw it.
--- Throws if the layout is not a version 3 layout, or has a widget with an unknown type or property.
---@arg layout The content of a `.regui` file.
---@arg source What the layout came from, for the messages.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "createGuiFromLayoutData",
    parameters = {
        { "layout", "table" },
        { "source", "string" }
    },
    returnType = "ReGui.ReGuiInterface"
})

--- Reads a `.regui` file into a root interface that holds its widgets. Call `render` on it to draw it.
--- Throws if the file cannot be read, is not a version 3 layout, or has a widget with an unknown type or property.
---@arg path The path of the file, like `$CONTENT_DATA/Gui/test.regui`.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "createGuiFromLayout",
    parameters = {
        { "path", "string" }
    },
    returnType = "ReGui.ReGuiInterface"
})

print("loaded LayoutLoader")