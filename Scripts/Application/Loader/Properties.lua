local internal = LoaderClass.internal

---Maps the type names of an instance property to the type the editor shows it as.
local PROPERTY_TYPES = {
    string = "String",
    number = "Float",
    integer = "Integer",
    boolean = "Boolean",
    UDim = "UDim",
    UDim2 = "UDim2",
    Vector2 = "Vector2",
    Vector3 = "Vector3",
    Vec3 = "Vector3",
    Color = "Color"
}

---Turns a value from the editor into what the property holds. Composite values are plain tables, shaped like the ones getWidgetProperties
---returns for the same type: UDim {scale, offset}, UDim2 {x = UDim, y = UDim}, Vector2 {x, y}, Vector3 {x, y, z}, Color {r, g, b, a}.
---@type table<ReGuiEditor.PropertyType, fun(value: any): any>
local VALUE_CONVERTERS = {
    Integer = function(value)
        return math.floor(value + 0.5)
    end,
    UDim = function(value)
        return sm.regui.UDim.new(value.scale, value.offset)
    end,
    UDim2 = function(value)
        return sm.regui.UDim2.new(value.x.scale, value.x.offset, value.y.scale, value.y.offset)
    end,
    Vector2 = function(value)
        return sm.regui.Vector2.new(value.x, value.y)
    end,
    Vector3 = function(value)
        return sm.vec3.new(value.x, value.y, value.z)
    end,
    Color = function(value)
        return sm.color.new(value.r, value.g, value.b, value.a)
    end
}

---@param types string[]
---@return ReGuiEditor.PropertyType?
local function getPropertyType(types)
    for _, typeName in ipairs(types) do
        if PROPERTY_TYPES[typeName] then
            return PROPERTY_TYPES[typeName]
        end
    end

    return nil
end

---Lists the property groups of a class: one per class in its inheritance chain, base class first.
---A group holds the properties that class itself defines, sorted by name. Groups without a showable property are left out.
---@param instanceClass InstanceClass
---@return { name: string, displayName: string, description: string, properties: { name: string, displayName: string, description: string, type: ReGuiEditor.PropertyType }[] }[]
local function getPropertyGroups(instanceClass)
    local groups = {
        {
            name = internal.BASE_TYPE_NAME,
            displayName = "Instance",
            description = "Base type of every instance.",
            properties = { { name = "name", displayName = "Name", description = "The name of the instance.", type = "String" } }
        }
    }

    local chain = {}
    local current = instanceClass
    while current do
        table.insert(chain, 1, current)
        current = current.baseClass
    end

    for _, class in ipairs(chain) do
        local properties = {}
        for name, definition in pairs(class.propertyDefinitions) do
            local propertyType = getPropertyType(definition.types)
            if propertyType then
                local property = { name = name, displayName = definition.displayName, description = definition.description, type = propertyType }
                if definition.options then
                    property.type = "Enum"
                    property.options = {}
                    for index, option in ipairs(definition.options) do
                        property.options[index] = option
                    end
                end

                properties[#properties + 1] = property
            end
        end

        if #properties > 0 then
            table.sort(properties, function(a, b) return a.name < b.name end)
            groups[#groups + 1] = { name = class.typename, displayName = class:getDisplayName(), description = class.description, properties = properties }
        end
    end

    return groups
end

---Called whether the editor needs information about a widget type. This is used to display the properties panel for the widget.
---@param widgetType string The type of the widget to get information about.
---@return ReGuiEditor.WidgetInfo? widgetInfo The information about the widget type, or nil if not found.
function LoaderClass:getWidgetInfo(widgetType)
    local success, instanceClass = pcall(sm.regui.instances.getClass, widgetType)
    if not success then
        return nil
    end

    return {
        name = instanceClass.typename,
        displayName = instanceClass:getDisplayName(),
        description = instanceClass.description,
        uniqueId = sm.uuid.generateNamed(internal.WIDGET_TYPE_NAMESPACE, instanceClass.typename),
        properties = getPropertyGroups(instanceClass)
    }
end

---Called when the editor requests the properties values of a widget.
---Grouped like `getWidgetInfo`: the key is the name of the class that defines the properties, the value maps each property name to its value.
---@param uniqueId Uuid The unique ID of the widget to get the property value for.
---@return ReGuiEditor.WidgetProperties? widgetProperties The properties of the widget, or nil if not found.
function LoaderClass:getWidgetProperties(uniqueId)
    if not self.gui then
        return nil
    end

    local instance = internal.findInstance(self.gui, uniqueId)
    if not instance then
        return nil
    end

    local output = {}
    for _, group in ipairs(getPropertyGroups(instance.instanceClass)) do
        local values = {}
        for _, property in ipairs(group.properties) do
            values[property.name] = instance.propertyValues[property.name]
        end

        output[group.name] = values
    end

    return output
end

---Called when the editor requests to set the properties values of a widget. The layout is rendered again afterwards.
---@param uniqueId Uuid The unique ID of the widget to set the property value for.
---@param propertyName string The name of the property to set.
---@param propertyValue ReGuiEditor.WidgetPropertiesData The value of the property to set.
---@return boolean success Whether the property was successfully set. If false, the property will not be set.
function LoaderClass:setWidgetProperty(uniqueId, propertyName, propertyValue)
    if not self.gui then
        return false
    end

    local instance = internal.findInstance(self.gui, uniqueId)
    if not instance then
        return false
    end

    local propertyType
    for _, group in ipairs(getPropertyGroups(instance.instanceClass)) do
        for _, property in ipairs(group.properties) do
            if property.name == propertyName then
                propertyType = property.type
            end
        end
    end

    if not propertyType then
        print("Failed to set " .. tostring(propertyName) .. ": the widget has no such property.")
        return false
    end

    local snapshot = internal.snapshotInstance(self.gui)

    local success, result = pcall(function()
        local converter = VALUE_CONVERTERS[propertyType]
        instance[propertyName] = converter and converter(propertyValue) or propertyValue
    end)

    if not success then
        print("Failed to set " .. propertyName .. ": " .. tostring(result))
        return false
    end

    internal.commitChange(self, snapshot)

    local rendered, renderError = pcall(self.gui.render, self.gui, true)
    if not rendered then
        print("Failed to render after setting " .. propertyName .. ": " .. tostring(renderError))
    end

    return true
end

---The type the editor shows a custom property as, or nil for a value it cannot edit.
---@param value any
---@return ReGuiEditor.CustomPropertyType?
local function getCustomPropertyType(value)
    local valueType = rawtype(value)
    if valueType == "string" then
        return "String"
    elseif valueType == "number" then
        return "Float"
    elseif valueType == "boolean" then
        return "Boolean"
    elseif valueType == "table" then
        return "Object"
    end

    return nil
end

---@generic T
---@param value T
---@return T
local function deepCopy(value)
    if rawtype(value) ~= "table" then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = deepCopy(child)
    end

    return copy
end

---Whether two values are the same, comparing tables by their content.
---@param left any
---@param right any
---@return boolean
local function valuesEqual(left, right)
    if rawtype(left) ~= "table" or rawtype(right) ~= "table" then
        return left == right
    end

    for key, child in pairs(left) do
        if not valuesEqual(child, right[key]) then
            return false
        end
    end

    for key in pairs(right) do
        if left[key] == nil then
            return false
        end
    end

    return true
end

---Called when the editor lists the custom properties of a widget: the JsonGui values that no property of its type covers.
---A value that is a table, like `ContainerData`, comes as an `Object` that holds its JSON text.
---@param uniqueId Uuid The unique ID of the widget.
---@return ReGuiEditor.CustomProperty[]? customProperties Sorted by name, or nil if the widget is not found or its type has no custom properties.
function LoaderClass:getCustomProperties(uniqueId)
    if not self.gui then
        return nil
    end

    local instance = internal.findInstance(self.gui, uniqueId)
    if not instance or not instance.instanceClass.customPropertiesAllowed then
        return nil
    end

    local output = {}
    for name, value in pairs(instance.customProperties) do
        local propertyType = getCustomPropertyType(value)
        if propertyType == "Object" then
            output[#output + 1] = { name = name, type = propertyType, value = sm.json.writeJsonString(value) }
        elseif propertyType then
            output[#output + 1] = { name = name, type = propertyType, value = value }
        end
    end

    table.sort(output, function(a, b)
        return a.name < b.name
    end)

    return output
end

---Called when the editor adds or changes a custom property. The layout is rendered again afterwards.
---@param uniqueId Uuid The unique ID of the widget.
---@param name string The JsonGui key, like `NeedMouse` or `onClick`.
---@param value string|number|boolean|table A table is stored as a copy.
---@return boolean success False if the widget is not found, does not take custom properties or the name is not allowed.
function LoaderClass:setCustomProperty(uniqueId, name, value)
    if not self.gui or rawtype(name) ~= "string" or name == "" or getCustomPropertyType(value) == nil then
        return false
    end

    local instance = internal.findInstance(self.gui, uniqueId)
    if not instance or not instance.instanceClass.customPropertiesAllowed then
        return false
    end

    if valuesEqual(instance.customProperties[name], value) then
        return true
    end

    local snapshot = internal.snapshotInstance(self.gui)
    instance.customProperties[name] = deepCopy(value)

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "setting " .. name)

    return true
end

---Called when the editor removes a custom property.
---@param uniqueId Uuid The unique ID of the widget.
---@param name string
---@return boolean success False if the widget has no such custom property.
function LoaderClass:removeCustomProperty(uniqueId, name)
    if not self.gui then
        return false
    end

    local instance = internal.findInstance(self.gui, uniqueId)
    if not instance or instance.customProperties[name] == nil then
        return false
    end

    local snapshot = internal.snapshotInstance(self.gui)
    instance.customProperties[name] = nil

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "removing " .. name)

    return true
end
