dofile("$CONTENT_DATA/Scripts/Library/LibraryLoader.lua")
dofile("$CONTENT_DATA/Scripts/Application/LayoutFormats.lua")

LoaderClass = class()

local WIDGET_TYPE_NAMESPACE = sm.uuid.new("5b9d6f0e-3c1a-4e57-9a52-0f6c2d8e7a41")

local BASE_TYPE_NAME = "ReGui.Instance"
local TYPE_NAMESPACE = "ReGui"
local RELAYOUT_VERSION = 3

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

local MAX_UNDO_STEPS = 100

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
            name = BASE_TYPE_NAME,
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

---@param instance ReGui.Instance
---@param uniqueId Uuid
---@return ReGui.Instance?
local function findInstance(instance, uniqueId)
    if instance.uniqueId == uniqueId then
        return instance
    end

    for _, child in ipairs(instance:getChildren()) do
        local found = findInstance(child, uniqueId)
        if found then
            return found
        end
    end

    return nil
end

---Copies a widget with its descendants into plain tables. The values are shared, not cloned: a property is replaced when it changes.
---@param instance ReGui.Instance
---@return table snapshot
local function snapshotInstance(instance)
    local propertyValues = {}
    for key, value in pairs(instance.propertyValues) do
        if key ~= "parent" then
            propertyValues[key] = value
        end
    end

    local customProperties = {}
    for key, value in pairs(instance.customProperties) do
        customProperties[key] = value
    end

    local changedProperties = {}
    for key in pairs(instance.changedProperties) do
        changedProperties[key] = true
    end

    local children = {}
    for index, child in ipairs(instance.childList) do
        children[index] = snapshotInstance(child)
    end

    return {
        type = instance.instanceClass.typename,
        uniqueId = instance.uniqueId,
        propertyValues = propertyValues,
        customProperties = customProperties,
        changedProperties = changedProperties,
        children = children
    }
end

---Builds a widget from a snapshot.
---@param data table
---@param parent ReGui.Instance
---@param keepUniqueIds boolean Whether the widgets keep the unique IDs of the snapshot; a paste needs new ones.
---@return ReGui.Instance
local function buildInstance(data, parent, keepUniqueIds)
    local instance = sm.regui.instances.create(data.type)

    for key, value in pairs(data.propertyValues) do
        instance.propertyValues[key] = value
    end

    for key, value in pairs(data.customProperties) do
        instance.customProperties[key] = value
    end

    for key in pairs(data.changedProperties) do
        instance.changedProperties[key] = true
    end

    if keepUniqueIds then
        instance.uniqueId = data.uniqueId
    end

    instance.parent = parent

    for _, child in ipairs(data.children) do
        buildInstance(child, instance, keepUniqueIds)
    end

    return instance
end

---@param self table
---@return { undo: table[], redo: table[], groupDepth: integer, groupSnapshot: table?, groupChanged: boolean }
local function getHistory(self)
    if not self.history then
        self.history = { undo = {}, redo = {}, groupDepth = 0, groupChanged = false }
    end

    return self.history
end

---Gives the snapshot the version it stands for, and the layout a new one. Saving remembers a version; the layout is unsaved while it is another.
---@param self table
---@param snapshot table The layout from before the change.
local function recordVersion(self, snapshot)
    local current = self.currentVersion or 0
    local nextVersion = self.nextVersion or 1

    snapshot.version = current
    self.currentVersion = nextVersion
    self.nextVersion = nextVersion + 1
end

local function pushUndo(history, snapshot)
    history.undo[#history.undo + 1] = snapshot
    if #history.undo > MAX_UNDO_STEPS then
        table.remove(history.undo, 1)
    end

    history.redo = {}
end

---Records that the layout changed. `snapshot` is the layout from before the change; inside a change group the group has its own snapshot.
---@param self table
---@param snapshot table
local function commitChange(self, snapshot)
    local history = getHistory(self)
    if history.groupDepth > 0 then
        history.groupChanged = true
        return
    end

    recordVersion(self, snapshot)
    pushUndo(history, snapshot)
end

---Draws the layout again after the editor changed it. A failure is printed, not thrown: the change itself already happened.
---@param gui ReGui.ReGuiInterface
---@param action string What changed, for the message.
local function renderAfter(gui, action)
    -- Forced: the widgets get every property again, so what the layout says is what is drawn, whatever an earlier render left.
    local success, errorMessage = pcall(gui.render, gui, true)
    if not success then
        print("Failed to render after " .. action .. ": " .. tostring(errorMessage))
    end
end

---Collects the names from `root` down to `target`, which is how the editor's JsonGui finds the widget that was built for an instance.
---@param instance ReGui.Instance
---@param target ReGui.Instance
---@param path string[]
---@return boolean found
local function getNamePath(instance, target, path)
    path[#path + 1] = instance.name
    if instance == target then
        return true
    end

    for _, child in ipairs(instance.childList) do
        if getNamePath(child, target, path) then
            return true
        end
    end

    path[#path] = nil
    return false
end

---Restores the layout to a snapshot: the children of the root are rebuilt with the same unique IDs, so the selection survives.
---@param self table
---@param snapshot table
local function restoreSnapshot(self, snapshot)
    local root = self.gui
    root:clearAllChildren()

    for key in pairs(root.propertyValues) do
        if key ~= "parent" then
            root.propertyValues[key] = nil
        end
    end

    for key, value in pairs(snapshot.propertyValues) do
        root.propertyValues[key] = value
    end

    for _, child in ipairs(snapshot.children) do
        buildInstance(child, root, true)
    end

    renderAfter(root, "restoring the layout")
end

---Picks a name for a pasted widget that no sibling has: `Frame1` becomes `Frame2` when `Frame1` is taken.
---@param parent ReGui.Instance
---@param name string
---@return string
local function getFreeName(parent, name)
    local taken = {}
    for _, child in ipairs(parent.childList) do
        taken[child.name] = true
    end

    if not taken[name] then
        return name
    end

    local stem = name:gsub("%d+$", "")
    local number = 1
    while taken[stem .. number] do
        number = number + 1
    end

    return stem .. number
end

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
        return { scale = value.scale, offset = value.offset }
    end,
    UDim2 = function(value)
        return { x = { scale = value.x.scale, offset = value.x.offset }, y = { scale = value.y.scale, offset = value.y.offset } }
    end,
    Vector2 = function(value)
        return { x = value.x, y = value.y }
    end,
    Color = function(value)
        return { r = value.r, g = value.g, b = value.b, a = value.a }
    end
}

---What a property of each class holds when the widget is new, as JSON text. A `.relayout` leaves such properties out.
---@type table<string, table<string, string>>
local defaultCache = {}

---@param instance ReGui.Instance
---@param name string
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
        type = typeName:gsub("^" .. TYPE_NAMESPACE .. "%.", ""),
        name = instance.name,
        properties = properties
    }

    if next(instance.customProperties) then
        local customProperties = {}
        for name, value in pairs(instance.customProperties) do
            customProperties[name] = value
        end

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

---Called when the editor is starting up.
function LoaderClass:init()
    if self.gui then
        self.gui = nil
    end
end

---Called when the script reloads. The layout stays: its widgets are built again from the new scripts, with the same unique IDs, so the selection and the undo history survive.
function LoaderClass:refresh()
    local old = self.gui
    if not old then
        return
    end

    local copied, snapshot = pcall(snapshotInstance, old)
    local created, gui = pcall(sm.regui.createGui)
    if not copied or not created then
        print("Failed to keep the layout while the scripts reloaded: " .. tostring(copied and gui or snapshot))
        return
    end

    self.gui = gui
    restoreSnapshot(self, snapshot)
    pcall(old.destroy, old)
end

---Called when the editor is updating.
---@param deltaTime number The time in seconds since the last update.
function LoaderClass:update(deltaTime)

end

---Called on a 40 TPS interval. Recommended to put your non-render logic here.
function LoaderClass:tick()

end

---Called when the editor has no layout: starts an empty one, a root interface without children.
---@return boolean success
function LoaderClass:newLayout()
    local success, gui = pcall(sm.regui.createGui)
    if not success then
        print("Failed to create an empty layout: " .. tostring(gui))
        return false
    end

    if self.gui then
        self.gui:destroy()
    end

    self.gui = gui
    self.history = nil
    self.currentVersion = 0
    self.nextVersion = 1
    self.savedVersion = 0
    self.gui:render()

    return true
end

---Called when the editor wants to load a new layout
---A `.relayout` is read as it is. A JsonGui `.gui` and a GuiInterface `.layout` are converted to one.
---@param layoutPath string The path to the layout file to load.
---@return boolean success Whether the layout was successfully loaded. If false, the editor will not load the layout.
function LoaderClass:loadLayout(layoutPath)
    local success, gui = pcall(function()
        return sm.regui.createGuiFromLayoutData(LayoutFormats.readAsRelayout(layoutPath), layoutPath)
    end)

    if not success then
        print("Failed to create GUI from layout " .. layoutPath .. ": " .. gui)
        return false
    end

    if self.gui then
        self.gui:destroy()
    end

    self.gui = gui
    self.history = nil
    self.currentVersion = 0
    self.nextVersion = 1
    self.savedVersion = 0
    self.gui:render()

    return true
end

---Called when the editor wants to get the layout tree for the current layout. This is used to display the Explorer panel in the editor.
---@return ReGuiEditor.LayoutTreeNode? layoutTreeRoot The root of the layout tree for the current layout, or nil if the layout tree is not available.
function LoaderClass:getLayoutTree()
    --return nil
    if not self.gui then
        return nil
    end

    ---@param child ReGui.Instance
    ---@return ReGuiEditor.LayoutTreeNode
    local function iterator(child)
        local output = {}
        output.uniqueId = child.uniqueId
        output.type = child.instanceClass.typename
        output.typeDisplayName = child.instanceClass:getDisplayName()
        output.name = child.name
        output.allowsChildren = child.instanceClass.childrenAllowed ~= false
        output.children = {}

        for index, grandchild in ipairs(child:getChildren()) do
            output.children[index] = iterator(grandchild)
        end

        return output
    end

    return iterator(self.gui)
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
        uniqueId = sm.uuid.generateNamed(WIDGET_TYPE_NAMESPACE, instanceClass.typename),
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

    local instance = findInstance(self.gui, uniqueId)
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

    local instance = findInstance(self.gui, uniqueId)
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

    local snapshot = snapshotInstance(self.gui)

    local success, result = pcall(function()
        local converter = VALUE_CONVERTERS[propertyType]
        instance[propertyName] = converter and converter(propertyValue) or propertyValue
    end)

    if not success then
        print("Failed to set " .. propertyName .. ": " .. tostring(result))
        return false
    end

    commitChange(self, snapshot)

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

    local instance = findInstance(self.gui, uniqueId)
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

    local instance = findInstance(self.gui, uniqueId)
    if not instance or not instance.instanceClass.customPropertiesAllowed then
        return false
    end

    if valuesEqual(instance.customProperties[name], value) then
        return true
    end

    local snapshot = snapshotInstance(self.gui)
    instance.customProperties[name] = deepCopy(value)

    commitChange(self, snapshot)
    renderAfter(self.gui, "setting " .. name)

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

    local instance = findInstance(self.gui, uniqueId)
    if not instance or instance.customProperties[name] == nil then
        return false
    end

    local snapshot = snapshotInstance(self.gui)
    instance.customProperties[name] = nil

    commitChange(self, snapshot)
    renderAfter(self.gui, "removing " .. name)

    return true
end

---Called when the editor opens the create menu. Lists the types of widget that the user can create inside another widget.
---@param parentUniqueId Uuid? When given, only the types the widget accepts as a new child are listed.
---@return { type: string, displayName: string, category: string }[] widgetTypes The type name, the name to show for it and its category, sorted by display name.
function LoaderClass:getWidgetTypes(parentUniqueId)
    local parent
    if parentUniqueId ~= nil then
        parent = self.gui and findInstance(self.gui, parentUniqueId)
        if not parent or not parent.instanceClass.childrenAllowed then
            return {}
        end
    end

    local widgetTypes = {}
    for typeName, instanceClass in pairs(sm.regui.instances.getClasses()) do
        if instanceClass.creatable and instanceClass.parentable then
            local isComponent = instanceClass.isComponent == true
            local isAccepted = true
            if parent and isComponent then
                for _, child in ipairs(parent:getChildren()) do
                    local childClass = child.instanceClass
                    if childClass.uniqueKind == instanceClass.uniqueKind
                        or (instanceClass.layoutKind and childClass.layoutKind) then
                        isAccepted = false
                        break
                    end
                end
            end

            if isAccepted then
                widgetTypes[#widgetTypes + 1] = {
                    type = typeName,
                    displayName = instanceClass:getDisplayName(),
                    category = isComponent and "UI Components" or "Widgets"
                }
            end
        end
    end

    table.sort(widgetTypes, function(a, b)
        if a.displayName ~= b.displayName then
            return a.displayName < b.displayName
        end

        return a.type < b.type
    end)

    return widgetTypes
end

---Called when the user creates a widget in the explorer.
---@param parentUniqueId Uuid The unique ID of the widget that gets the new widget as its last child.
---@param widgetType string The type of the widget to create, one of `getWidgetTypes`.
---@return Uuid? uniqueId The unique ID of the new widget, or nil if it could not be created.
function LoaderClass:createWidget(parentUniqueId, widgetType)
    if not self.gui then
        return nil
    end

    local parent = findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = snapshotInstance(self.gui)
    local success, widget = pcall(parent.createWidget, parent, widgetType)
    if not success then
        print("Failed to create " .. tostring(widgetType) .. ": " .. tostring(widget))
        return nil
    end

    commitChange(self, snapshot)
    renderAfter(self.gui, "creating " .. widget.name)
    return widget.uniqueId
end

---Called when the user deletes a widget in the explorer. The widget's children are deleted with it.
---@param uniqueId Uuid The unique ID of the widget to delete. The root cannot be deleted.
---@return boolean success Whether the widget was deleted.
function LoaderClass:deleteWidget(uniqueId)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = findInstance(self.gui, uniqueId)
    if not widget then
        return false
    end

    local name = widget.name
    local snapshot = snapshotInstance(self.gui)
    local success, errorMessage = pcall(widget.destroy, widget)
    if not success then
        print("Failed to delete " .. name .. ": " .. tostring(errorMessage))
        return false
    end

    commitChange(self, snapshot)
    renderAfter(self.gui, "deleting " .. name)
    return true
end

---Called when the editor needs to draw the selection over the render view.
---@param uniqueId Uuid The unique ID of the widget.
---@return { x: number, y: number, width: number, height: number }? bounds The rectangle the widget really got when it was drawn, in render target pixels, or nil if it was not drawn.
function LoaderClass:getWidgetBounds(uniqueId)
    if not self.gui then
        return nil
    end

    local widget = findInstance(self.gui, uniqueId)
    if not widget then
        return nil
    end

    local path = {}
    if not getNamePath(self.gui, widget, path) then
        return nil
    end

    -- Ask the gui instead of calculating: skins and the anchoring of the root move widgets in ways the layout does not say.
    local x, y, width, height = self.gui.gui:getWidgetBounds(path)
    if not x then
        return nil
    end

    return { x = x, y = y, width = width, height = height }
end

---Called when the user drops a widget in the explorer. Gives it a new parent and a place among the children of that parent.
---@param uniqueId Uuid The unique ID of the widget to move. The root cannot be moved.
---@param parentUniqueId Uuid The unique ID of the new parent. It cannot be the widget or one of its descendants.
---@param index integer The place of the widget in the children of the new parent once it moved, starting at 1. Clamped to the list.
---@return boolean success Whether the widget was moved.
function LoaderClass:moveWidget(uniqueId, parentUniqueId, index)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = findInstance(self.gui, uniqueId)
    local parent = findInstance(self.gui, parentUniqueId)
    if not widget or not parent then
        return false
    end

    local snapshot = snapshotInstance(self.gui)
    local success, errorMessage = pcall(function()
        widget.parent = parent

        local children = parent.childList
        for position, child in ipairs(children) do
            if child == widget then
                table.remove(children, position)
                break
            end
        end

        table.insert(children, math.max(1, math.min(index, #children + 1)), widget)
    end)

    if not success then
        print("Failed to move " .. widget.name .. ": " .. tostring(errorMessage))
        return false
    end

    commitChange(self, snapshot)
    renderAfter(self.gui, "moving " .. widget.name)
    return true
end

---Called when the editor starts a change that is made of several calls, like moving a widget by changing its position and size.
---They become one undo step. Every call needs an `endChangeGroup`.
function LoaderClass:beginChangeGroup()
    local history = getHistory(self)
    if history.groupDepth == 0 and self.gui then
        history.groupSnapshot = snapshotInstance(self.gui)
        history.groupChanged = false
    end

    history.groupDepth = history.groupDepth + 1
end

function LoaderClass:endChangeGroup()
    local history = getHistory(self)
    history.groupDepth = math.max(0, history.groupDepth - 1)

    if history.groupDepth == 0 and history.groupChanged and history.groupSnapshot then
        recordVersion(self, history.groupSnapshot)
        pushUndo(history, history.groupSnapshot)
    end

    if history.groupDepth == 0 then
        history.groupSnapshot = nil
        history.groupChanged = false
    end
end

---@return boolean success Whether there was a change to undo.
function LoaderClass:undo()
    local history = getHistory(self)
    local snapshot = table.remove(history.undo)
    if not snapshot or not self.gui then
        return false
    end

    local current = snapshotInstance(self.gui)
    current.version = self.currentVersion or 0
    history.redo[#history.redo + 1] = current

    restoreSnapshot(self, snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

---@return boolean success Whether there was a change to redo.
function LoaderClass:redo()
    local history = getHistory(self)
    local snapshot = table.remove(history.redo)
    if not snapshot or not self.gui then
        return false
    end

    local current = snapshotInstance(self.gui)
    current.version = self.currentVersion or 0
    history.undo[#history.undo + 1] = current

    restoreSnapshot(self, snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

---Called by the editor to enable its undo, redo and paste commands.
---@return { canUndo: boolean, canRedo: boolean, canPaste: boolean, isDirty: boolean } state
function LoaderClass:getHistoryState()
    local history = getHistory(self)
    return {
        canUndo = #history.undo > 0,
        canRedo = #history.redo > 0,
        canPaste = self.clipboard ~= nil,
        isDirty = (self.currentVersion or 0) ~= (self.savedVersion or 0)
    }
end

---Called after the editor wrote the layout to a file: the layout counts as unchanged until the next change.
function LoaderClass:markSaved()
    self.savedVersion = self.currentVersion or 0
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

        return sm.json.writeJsonString({ version = RELAYOUT_VERSION, metadata = { filename = path }, data = data }, false)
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

---Called when the user copies or cuts widgets. They wait, each with its descendants, to be pasted together.
---@param uniqueIds Uuid[] The unique IDs of the widgets, none inside another. The root cannot be copied.
---@return boolean success
function LoaderClass:copyWidgets(uniqueIds)
    if not self.gui or #uniqueIds == 0 then
        return false
    end

    local clipboard = {}
    for _, uniqueId in ipairs(uniqueIds) do
        if self.gui.uniqueId == uniqueId then
            return false
        end

        local widget = findInstance(self.gui, uniqueId)
        if not widget then
            return false
        end

        clipboard[#clipboard + 1] = snapshotInstance(widget)
    end

    self.clipboard = clipboard
    return true
end

---Called when the user pastes. The copies are the last children of the parent and get new unique IDs. One undo step.
---@param parentUniqueId Uuid The unique ID of the widget that gets the copies.
---@return Uuid[]? uniqueIds The unique IDs of the copies, or nil if nothing was pasted.
function LoaderClass:pasteWidgets(parentUniqueId)
    if not self.gui or not self.clipboard then
        return nil
    end

    local parent = findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = snapshotInstance(self.gui)
    local success, copies = pcall(function()
        local created = {}
        for _, data in ipairs(self.clipboard) do
            local copy = buildInstance(data, parent, false)
            copy.name = getFreeName(parent, data.propertyValues.name or copy.name)
            created[#created + 1] = copy
        end

        return created
    end)

    if not success then
        print("Failed to paste: " .. tostring(copies))
        restoreSnapshot(self, snapshot)
        return nil
    end

    local uniqueIds = {}
    for _, copy in ipairs(copies) do
        uniqueIds[#uniqueIds + 1] = copy.uniqueId
    end

    commitChange(self, snapshot)
    renderAfter(self.gui, "pasting " .. #uniqueIds .. " widget(s)")
    return uniqueIds
end

---Called when the user clicks the render view, to select what is drawn there.
---@param mousePositionX number The X position of the mouse in the render view, in render target pixels.
---@param mousePositionY number The Y position of the mouse in the render view.
---@return Uuid? uniqueId The unique ID of the widget under the mouse position, or nil if no widget is under the mouse.
function LoaderClass:getWidgetUnderMouse(mousePositionX, mousePositionY)
    if not self.gui then
        return nil
    end

    local path = self.gui.gui:getWidgetPathAt(mousePositionX, mousePositionY)
    if not path or path[1] ~= self.gui.name then
        return nil
    end

    -- Follow the names for as long as they lead to widgets of the layout: what is drawn below that, like a skin, belongs to the last one.
    local instance = self.gui
    for index = 2, #path do
        local nextInstance
        for _, child in ipairs(instance.childList) do
            if child.name == path[index] then
                nextInstance = child
                break
            end
        end

        if not nextInstance then
            break
        end

        instance = nextInstance
    end

    if instance == self.gui then
        return nil
    end

    return instance.uniqueId
end
