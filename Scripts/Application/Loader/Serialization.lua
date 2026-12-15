local internal = LoaderClass.internal

---@param instanceClass InstanceClass
---@param name string
---@return table?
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

---Turns a property value into what a `.relayout` file holds; the reverse of what the layout loader reads.
---@type table<string, fun(value: any): any>
local VALUE_SERIALIZERS = {
    UDim = function(value)
        return {
            scale = value.scale,
            offset = value.offset
        }
    end,

    UDim2 = function(value)
        return {
            x = {
                scale = value.x.scale,
                offset = value.x.offset
            },
            y = {
                scale = value.y.scale,
                offset = value.y.offset
            }
        }
    end,

    Vector2 = function(value)
        return {
            x = value.x,
            y = value.y
        }
    end,

    Color = function(value)
        return {
            r = value.r,
            g = value.g,
            b = value.b,
            a = value.a
        }
    end
}

---@type table<string, table<string, string>> What a property of each class holds when the widget is new, as JSON text. A `.relayout` leaves such properties out.
local defaultCache = {}

---@param definition table
---@param value any
---@return any serialized
local function serializeValue(definition, value)
    local serialize
    for _, typeName in ipairs(definition.types) do
        serialize = serialize or VALUE_SERIALIZERS[typeName]
    end

    return serialize and serialize(value) or value
end

---@param instanceClass table
---@return table<string, string>
local function getDefaults(instanceClass)
    local typeName = instanceClass.typename
    if defaultCache[typeName] then
        return defaultCache[typeName]
    end

    local defaults = {}
    local fresh = sm.regui.instances.create(typeName)
    for name, value in pairs(fresh.propertyValues) do
        local definition = name ~= "name" and name ~= "parent" and findPropertyDefinition(instanceClass, name)
        if definition then
            defaults[name] = sm.json.writeJsonString({ serializeValue(definition, value) })
        end
    end

    fresh:destroy()
    defaultCache[typeName] = defaults

    return defaults
end

---@param instance ReGui.Instance
---@return table node
local function serializeInstance(instance)
    local properties = {}
    local defaults = getDefaults(instance.instanceClass)
    for name, value in pairs(instance.propertyValues) do
        local definition = name ~= "name" and name ~= "parent" and findPropertyDefinition(instance.instanceClass, name)
        if definition then
            local serialized = serializeValue(definition, value)
            if sm.json.writeJsonString({ serialized }) ~= defaults[name] then
                properties[name] = serialized
            end
        end
    end

    local typeName = instance.instanceClass.typename

    local node = {
        type = typeName:gsub("^" .. internal.TYPE_NAMESPACE .. "%.", ""),
        name = instance.name,
        properties = properties
    }

    if next(instance.customProperties) then
        local customProperties = {}
        copyTableData(instance.customProperties, customProperties)

        node.customProperties = customProperties
    end

    if #instance.childList > 0 then
        local children = {}
        for index, child in ipairs(instance.childList) do
            children[index] = serializeInstance(child)
        end

        node.children = children
    end

    return node
end

---Turns what the layout holds into the text of a file.
---@param self table
---@param path string The file the text is for.
---@param format "relayout"|"jsongui"|"guiinterface"
---@return string text
local function serializeLayout(self, path, format)
    if not self.gui then
        error("No layout is loaded.", 0)
    end

    if format == "relayout" then
        local data = {}
        for index, child in ipairs(self.gui.childList) do
            data[index] = serializeInstance(child)
        end

        return sm.json.writeJsonString({
            version = internal.RELAYOUT_VERSION,
            metadata = {
                filename = path
            },
            data = data
        }, false)
    end

    local rendered = self.gui:render()
    if format == "jsongui" then
        return sm.json.writeJsonString(LayoutFormats.toJsonGui(rendered, self.gui), true)
    end

    if format == "guiinterface" then
        return LayoutFormats.toGuiInterface(rendered)
    end

    error("Unknown layout format '" .. tostring(format) .. "'.", 0)
end

---Writes the layout to a file. Returns nothing when it worked, and the reason when it did not.
---@param self table
---@param path string
---@param format string
---@return string? errorMessage
local function writeLayout(self, path, format)
    local success, result = pcall(function()
        reguieditor.fs.writeText(path, serializeLayout(self, path, format))
    end)

    if success then
        return nil
    end

    -- The location Lua puts in front of a message means nothing to the user.
    local message = tostring(result):gsub("^[^\n]-:%d+: ", "")
    print("Failed to write " .. path .. ": " .. message)

    return message
end

---Called when the user saves. The layout counts as unchanged afterwards.
---@param path string The file to write.
---@param format "relayout"|"jsongui"|"guiinterface" The format of the file.
---@return string? errorMessage Nil when it worked.
function LoaderClass:saveLayout(path, format)
    local errorMessage = writeLayout(self, path, format)
    if not errorMessage then
        self:markSaved()
    end

    return errorMessage
end

---Called when the user exports. The layout stays as it is.
---@param path string The file to write.
---@param format "relayout"|"jsongui"|"guiinterface" The format of the file.
---@return string? errorMessage Nil when it worked.
function LoaderClass:exportLayout(path, format)
    return writeLayout(self, path, format)
end
