dofile("$CONTENT_DATA/Scripts/Library/LibraryLoader.lua")

dofile("$CONTENT_DATA/Scripts/Editor/LayoutFormats.lua")

LoaderClass = class()

---@param instance ReGui.Instance
---@param uniqueId Uuid
---@return ReGui.Instance?
function LoaderClass.findInstance(instance, uniqueId)
    if instance.uniqueId == uniqueId then
        return instance
    end

    for _, child in ipairs(instance:getChildren()) do
        local found = LoaderClass.findInstance(child, uniqueId)
        if found then
            return found
        end
    end

    return nil
end

--- Called when the editor is starting up.
function LoaderClass:init()
    if self.gui then
        self.gui = nil
    end
end

--- Called when the script reloads. The layout stays: its widgets are built again from the new scripts, with the same unique IDs, so the selection and the undo history survive.
function LoaderClass:refresh()
    local old = self.gui
    if not old then
        return
    end

    local copied, snapshot = pcall(LoaderClass.snapshotInstance, old)
    local created, gui = pcall(sm.regui.createGui)
    if not copied or not created then
        print("Failed to keep the layout while the scripts reloaded: " .. tostring(copied and gui or snapshot))
        return
    end

    self.gui = gui

    self:restoreSnapshot(snapshot)

    pcall(old.destroy, old)
end

--- Called when the editor is updating.
---@param deltaTime number The time in seconds since the last update.
---@diagnostic disable-next-line: unused-local
function LoaderClass:update(deltaTime)

end

--- Called many times a second, with the real time since the last call. Moves the videos on.
---@param deltaTime number The time in seconds since the last call.
function LoaderClass:frame(deltaTime)
    sm.regui.update(deltaTime)
end

--- Called on a 40 TPS interval. Recommended to put your non-render logic here.
function LoaderClass:tick()

end

--- Called when the editor has no layout: starts an empty one, a root interface without children.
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

--- Called when the editor wants to load a new layout
--- A `.regui` is read as it is. A JsonGui `.gui` and a GuiInterface `.layout` are converted to one.
---@param layoutPath string The path to the layout file to load.
---@return boolean success Whether the layout was successfully loaded. If false, the editor will not load the layout.
function LoaderClass:loadLayout(layoutPath)
    local success, gui = pcall(function()
        return sm.regui.createGuiFromLayoutData(layoutFormats.readAsRegui(layoutPath), layoutPath)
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

--- Called when the editor wants to get the layout tree for the current layout. This is used to display the Explorer panel in the editor.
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

-- Properties --
--- Maps the type names of an instance property to the type the editor shows it as.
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

--- Lists the property groups of a class: one per class in its inheritance chain, base class first.
--- A group holds the properties that class itself defines, sorted by name. Groups without a showable property are left out.
---@param instanceClass InstanceClass
---@return { name: string, displayName: string, description: string, properties: { name: string, displayName: string, description: string, type: ReGuiEditor.PropertyType }[] }[]
local function getPropertyGroups(instanceClass)
    local groups = {
        {
            name = "ReGui.Instance",
            displayName = "Instance",
            description = sm.regui.docs.get("ReGui.Instance"),
            properties = {
                {
                    name = "name",
                    displayName = "Name",
                    description = sm.regui.docs.get("ReGui.Instance", "name"),
                    type = "String"
                }
            }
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
                local property = {
                    name = name,
                    displayName = definition.displayName,
                    description = sm.regui.docs.get(class.typename, name),
                    type = propertyType
                }

                if definition.picker then
                    property.picker = definition.picker
                end

                if definition.range then
                    property.min = definition.range[1]
                    if type(definition.range[2]) == "string" then
                        property.maxFrom = definition.range[2]
                    else
                        property.max = definition.range[2]
                    end
                end

                if definition.options then
                    property.type = "Enum"
                    property.options = {}

                    copyTableData(definition.options, property.options)
                end

                properties[#properties + 1] = property
            end
        end

        if #properties > 0 then
            table.sort(properties, function(a, b)
                return a.name < b.name
            end)

            groups[#groups + 1] = {
                name = class.typename,
                displayName = class:getDisplayName(),
                description = sm.regui.docs.get(class.typename),
                properties = properties
            }
        end
    end

    return groups
end

--- Called whether the editor needs information about a widget type. This is used to display the properties panel for the widget.
---@param widgetType string The type of the widget to get information about.
---@return ReGuiEditor.WidgetInfo? widgetInfo The information about the widget type, or nil if not found.
function LoaderClass:getWidgetInfo(widgetType)
    local success, instanceClass = pcall(sm.regui.instances.getInstanceClass, widgetType)
    if not success then
        return nil
    end

    local widgetInfo = {
        name = instanceClass.typename,
        displayName = instanceClass:getDisplayName(),
        description = sm.regui.docs.get(instanceClass.typename),
        properties = getPropertyGroups(instanceClass)
    }

    sm.regui.metaGenerator.reportMissingDescriptions(false)

    return widgetInfo
end

--- Called when the editor requests the properties values of a widget.
--- Grouped like `getWidgetInfo`: the key is the name of the class that defines the properties, the value maps each property name to its value.
---@param uniqueId Uuid The unique ID of the widget to get the property value for.
---@return ReGuiEditor.WidgetProperties? widgetProperties The properties of the widget, or nil if not found.
function LoaderClass:getWidgetProperties(uniqueId)
    if not self.gui then
        return nil
    end

    local instance = LoaderClass.findInstance(self.gui, uniqueId)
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

--- Called when the editor requests to set the properties values of a widget. The layout is rendered again afterwards.
---@param uniqueId Uuid The unique ID of the widget to set the property value for.
---@param propertyName string The name of the property to set.
---@param propertyValue ReGuiEditor.WidgetPropertiesData The value of the property to set.
---@return boolean success Whether the property was successfully set. If false, the property will not be set.
function LoaderClass:setWidgetProperty(uniqueId, propertyName, propertyValue)
    if not self.gui then
        return false
    end

    local instance = LoaderClass.findInstance(self.gui, uniqueId)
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

    local snapshot = LoaderClass.snapshotInstance(self.gui)

    local success, result = pcall(function()
        if propertyType == "Integer" then
            propertyValue = math.floor(propertyValue --[[@as number]] + 0.5)
        end

        instance[propertyName] = sm.regui.propertyValues.decodePropertyValue({ propertyType }, propertyValue)
    end)

    if not success then
        print("Failed to set " .. propertyName .. ": " .. tostring(result))
        return false
    end

    self:commitChange(snapshot)

    local rendered, renderError = pcall(self.gui.render, self.gui, true)
    if not rendered then
        print("Failed to render after setting " .. propertyName .. ": " .. tostring(renderError))
    end

    return true
end

--- The type the editor shows a custom property as, or nil for a value it cannot edit.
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

--- Whether two values are the same, comparing tables by their content.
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

--- Called when the editor lists the custom properties of a widget: the JsonGui values that no property of its type covers.
--- A value that is a table, like `ContainerData`, comes as an `Object` that holds its JSON text.
---@param uniqueId Uuid The unique ID of the widget.
---@return ReGuiEditor.CustomProperty[]? customProperties Sorted by name, or nil if the widget is not found or its type has no custom properties.
function LoaderClass:getCustomProperties(uniqueId)
    if not self.gui then
        return nil
    end

    local instance = LoaderClass.findInstance(self.gui, uniqueId)
    if not instance or not instance.instanceClass.customPropertiesAllowed then
        return nil
    end

    local output = {}
    for name, value in pairs(instance.customProperties) do
        local propertyType = getCustomPropertyType(value)
        if propertyType == "Object" then
            output[#output + 1] = {
                name = name,
                type = propertyType,
                value = sm.json.writeJsonString(value)
            }
        elseif propertyType then
            output[#output + 1] = {
                name = name,
                type = propertyType,
                value = value
            }
        end
    end

    table.sort(output, function(a, b)
        return a.name < b.name
    end)

    return output
end

--- Called when the editor adds or changes a custom property. The layout is rendered again afterwards.
---@param uniqueId Uuid The unique ID of the widget.
---@param name string The JsonGui key, like `NeedMouse` or `onClick`.
---@param value string|number|boolean|table A table is stored as a copy.
---@return boolean success False if the widget is not found, does not take custom properties or the name is not allowed.
function LoaderClass:setCustomProperty(uniqueId, name, value)
    if not self.gui or rawtype(name) ~= "string" or name == "" or getCustomPropertyType(value) == nil then
        return false
    end

    local instance = LoaderClass.findInstance(self.gui, uniqueId)
    if not instance or not instance.instanceClass.customPropertiesAllowed then
        return false
    end

    if valuesEqual(instance.customProperties[name], value) then
        return true
    end

    local snapshot = LoaderClass.snapshotInstance(self.gui)
    instance.customProperties[name] = deepCopy(value)

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "setting " .. name)
    return true
end

--- Called when the editor removes a custom property.
---@param uniqueId Uuid The unique ID of the widget.
---@param name string
---@return boolean success False if the widget has no such custom property.
function LoaderClass:removeCustomProperty(uniqueId, name)
    if not self.gui then
        return false
    end

    local instance = LoaderClass.findInstance(self.gui, uniqueId)
    if not instance or instance.customProperties[name] == nil then
        return false
    end

    local snapshot = LoaderClass.snapshotInstance(self.gui)
    instance.customProperties[name] = nil

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "removing " .. name)
    return true
end
-- History --
local MAX_UNDO_STEPS = 256

--- Copies a widget with its descendants into plain tables. The values are shared, not cloned: a property is replaced when it changes.
---@param instance ReGui.Instance
---@return table snapshot
function LoaderClass.snapshotInstance(instance)
    local propertyValues = {}
    for key, value in pairs(instance.propertyValues) do
        if key ~= "parent" then
            propertyValues[key] = value
        end
    end

    local customProperties = {}
    copyTableData(instance.customProperties, customProperties)

    local changedProperties = {}
    copyTableData(instance.changedProperties, changedProperties)

    local children = {}
    for index, child in ipairs(instance.childList) do
        children[index] = LoaderClass.snapshotInstance(child)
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

--- Builds a widget from a snapshot.
---@param data table
---@param parent ReGui.Instance
---@param keepUniqueIds boolean Whether the widgets keep the unique IDs of the snapshot; a paste needs new ones.
---@return ReGui.Instance
function LoaderClass.buildInstance(data, parent, keepUniqueIds)
    local instance = sm.regui.instances.createInstance(data.type)
    copyTableData(data.propertyValues, instance.propertyValues)
    copyTableData(data.customProperties, instance.customProperties)
    copyTableData(data.changedProperties, instance.changedProperties)

    if keepUniqueIds then
        instance.uniqueId = data.uniqueId
    end

    instance.parent = parent

    for _, child in ipairs(data.children) do
        LoaderClass.buildInstance(child, instance, keepUniqueIds)
    end

    return instance
end

---@param self table
---@return { undo: table[], redo: table[], groupDepth: integer, groupSnapshot: table?, groupChanged: boolean }
local function getHistory(self)
    if not self.history then
        self.history = {
            undo = {},
            redo = {},

            groupDepth = 0,
            groupChanged = false
        }
    end

    return self.history
end

--- Gives the snapshot the version it stands for, and the layout a new one. Saving remembers a version; the layout is unsaved while it is another.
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

--- Records that the layout changed. `snapshot` is the layout from before the change; inside a change group the group has its own snapshot.
---@param self table
---@param snapshot table
function LoaderClass:commitChange(snapshot)
    local history = getHistory(self)
    if history.groupDepth > 0 then
        history.groupChanged = true
        return
    end

    recordVersion(self, snapshot)
    pushUndo(history, snapshot)
end

--- Draws the layout again after the editor changed it. A failure is printed, not thrown: the change itself already happened.
---@param gui ReGui.ReGuiInterface
---@param action string What changed, for the message.
function LoaderClass.renderAfter(gui, action)
    -- Forced: the widgets get every property again, so what the layout says is what is drawn, whatever an earlier render left.
    local success, errorMessage = pcall(gui.render, gui, true)
    if not success then
        print("Failed to render after " .. action .. ": " .. tostring(errorMessage))
    end
end

--- Restores the layout to a snapshot: the children of the root are rebuilt with the same unique IDs, so the selection survives.
---@param self table
---@param snapshot table
function LoaderClass:restoreSnapshot(snapshot)
    self.gui:clearAllChildren()

    for key in pairs(self.gui.propertyValues) do
        if key ~= "parent" then
            self.gui.propertyValues[key] = nil
        end
    end

    for key, value in pairs(snapshot.propertyValues) do
        self.gui.propertyValues[key] = value
    end

    for _, child in ipairs(snapshot.children) do
        LoaderClass.buildInstance(child, self.gui, true)
    end

    LoaderClass.renderAfter(self.gui, "restoring the layout")
end

--- Called when the editor starts a change that is made of several calls, like moving a widget by changing its position and size.
--- They become one undo step. Every call needs an `endChangeGroup`.
function LoaderClass:beginChangeGroup()
    local history = getHistory(self)
    if history.groupDepth == 0 and self.gui then
        history.groupSnapshot = LoaderClass.snapshotInstance(self.gui)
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
function LoaderClass:undoChange()
    local history = getHistory(self)

    local snapshot = table.remove(history.undo)
    if not snapshot or not self.gui then
        return false
    end

    local current = LoaderClass.snapshotInstance(self.gui)
    current.version = self.currentVersion or 0

    history.redo[#history.redo + 1] = current

    self:restoreSnapshot(snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

---@return boolean success Whether there was a change to redo.
function LoaderClass:redoChange()
    local history = getHistory(self)

    local snapshot = table.remove(history.redo)
    if not snapshot or not self.gui then
        return false
    end

    local current = LoaderClass.snapshotInstance(self.gui)
    current.version = self.currentVersion or 0

    history.undo[#history.undo + 1] = current

    self:restoreSnapshot(snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

--- Called by the editor to enable its undo, redo and paste commands.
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

--- Called after the editor wrote the layout to a file: the layout counts as unchanged until the next change.
function LoaderClass:markLayoutSaved()
    self.savedVersion = self.currentVersion or 0
end
-- Serialization --
---@type table<string, table<string, string>> What a property of each class holds when the widget is new, as JSON text. A `.regui` leaves such properties out.
local defaultCache = {}

---@param instanceClass table
---@return table<string, string>
local function getDefaults(instanceClass)
    local typeName = instanceClass.typename
    if defaultCache[typeName] then
        return defaultCache[typeName]
    end

    local defaults = {}
    local fresh = sm.regui.instances.createInstance(typeName)
    for name, value in pairs(fresh.propertyValues) do
        local definition = name ~= "name" and name ~= "parent" and sm.regui.propertyValues.findPropertyDefinition(instanceClass, name)
        if definition then
            defaults[name] = sm.json.writeJsonString({ sm.regui.propertyValues.encodePropertyValue(definition.types, value) })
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
        local definition = name ~= "name" and name ~= "parent" and sm.regui.propertyValues.findPropertyDefinition(instance.instanceClass, name)
        if definition then
            local serialized = sm.regui.propertyValues.encodePropertyValue(definition.types, value)
            if sm.json.writeJsonString({ serialized }) ~= defaults[name] then
                properties[name] = serialized
            end
        end
    end

    local typeName = instance.instanceClass.typename

    local node = {
        type = typeName:gsub("^ReGui%.", ""),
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

--- Turns what the layout holds into the text of a file.
---@param self table
---@param path string The file the text is for.
---@param format "regui"|"jsongui"|"guiinterface"
---@return string text
local function serializeLayout(self, path, format)
    if not self.gui then
        error("No layout is loaded.", 0)
    end

    if format == "regui" then
        local data = {}
        for index, child in ipairs(self.gui.childList) do
            data[index] = serializeInstance(child)
        end

        return sm.json.writeJsonString({
            version = 3,
            metadata = {
                filename = path
            },
            data = data
        }, false)
    end

    local rendered = self.gui:render()
    if format == "jsongui" then
        return sm.json.writeJsonString(layoutFormats.toJsonGui(rendered, self.gui), true)
    end

    if format == "guiinterface" then
        return layoutFormats.toGuiInterface(rendered)
    end

    error("Unknown layout format '" .. tostring(format) .. "'.", 0)
end

--- Writes the layout to a file. Returns nothing when it worked, and the reason when it did not.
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

--- Called when the user saves. The layout counts as unchanged afterwards.
---@param path string The file to write.
---@param format "regui"|"jsongui"|"guiinterface" The format of the file.
---@return string? errorMessage Nil when it worked.
function LoaderClass:saveLayout(path, format)
    local errorMessage = writeLayout(self, path, format)
    if not errorMessage then
        self:markLayoutSaved()
    end

    return errorMessage
end

--- Called when the user exports. The layout stays as it is.
---@param path string The file to write.
---@param format "regui"|"jsongui"|"guiinterface" The format of the file.
---@return string? errorMessage Nil when it worked.
function LoaderClass:exportLayout(path, format)
    return writeLayout(self, path, format)
end
-- Widgets --
--- Collects the names from `root` down to `target`, which is how the editor's JsonGui finds the widget that was built for an instance.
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

--- Picks a name for a pasted widget that no sibling has: `Frame1` becomes `Frame2` when `Frame1` is taken.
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

--- Called when the editor opens the create menu. Lists the types of widget that the user can create inside another widget.
---@param parentUniqueId Uuid? When given, only the types the widget accepts as a new child are listed.
---@return { type: string, displayName: string, category: string, isComponent: boolean, mod: string }[] widgetTypes The type name, the name to show for it, its category (`Widgets` or `UI Components` unless the class sets one), whether it is a UI component, and the id of the mod that defined it, sorted by display name.
function LoaderClass:getWidgetTypes(parentUniqueId)
    local parent
    if parentUniqueId ~= nil then
        parent = self.gui and LoaderClass.findInstance(self.gui, parentUniqueId)
        if not parent or not parent.instanceClass.childrenAllowed then
            return {}
        end
    end

    local widgetTypes = {}
    for typeName, instanceClass in pairs(sm.regui.instances.getInstanceClasses()) do
        if instanceClass.creatable and instanceClass.parentable then
            local isComponent = instanceClass.isComponent == true
            local isAccepted = true

            if parent and isComponent then
                for _, child in ipairs(parent:getChildren()) do
                    local childClass = child.instanceClass

                    if childClass.uniqueKind == instanceClass.uniqueKind or (instanceClass.layoutKind and childClass.layoutKind) then
                        isAccepted = false
                        break
                    end
                end
            end

            if isAccepted then
                widgetTypes[#widgetTypes + 1] = {
                    type = typeName,
                    displayName = instanceClass:getDisplayName(),
                    category = instanceClass:getCategory() or (isComponent and "UI Components" or "Widgets"),
                    isComponent = isComponent,
                    mod = instanceClass.modId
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

--- Whether the widget or one of its children is of a class that a mod defined.
---@param instance ReGui.Instance
---@param modId string
---@return boolean
local function usesMod(instance, modId)
    if instance.instanceClass.modId == modId then
        return true
    end

    for _, child in ipairs(instance:getChildren()) do
        if usesMod(child, modId) then
            return true
        end
    end

    return false
end

--- Called before an addon is disabled. Tells why it cannot be: the layout that is open has its widgets, or classes of other mods inherit from its classes.
---@param modId string The id of the mod of the addon.
---@return string reason The reason, or an empty text when the addon can be disabled.
function LoaderClass:getAddonBlocker(modId)
    if self.gui and usesMod(self.gui, modId) then
        return "The layout that is open has widgets of this addon. Delete them first."
    end

    local dependents = sm.regui.instanceManager.findDependents(modId)
    if #dependents > 0 then
        return "Classes of other mods inherit from its widgets: " .. table.concat(dependents, ", ") .. "."
    end

    return ""
end

--- Called when an addon is disabled, after its `shutdown`: forgets its classes, types and descriptions.
---@param modId string The id of the mod of the addon.
function LoaderClass:unloadAddon(modId)
    sm.regui.instanceManager.unloadMod(modId)
end

--- Called when the user creates a widget in the explorer.
---@param parentUniqueId Uuid The unique ID of the widget that gets the new widget as its last child.
---@param widgetType string The type of the widget to create, one of `getWidgetTypes`.
---@return Uuid? uniqueId The unique ID of the new widget, or nil if it could not be created.
function LoaderClass:createWidget(parentUniqueId, widgetType)
    if not self.gui then
        return nil
    end

    local parent = LoaderClass.findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = LoaderClass.snapshotInstance(self.gui)
    local success, widget = pcall(parent.createWidget, parent, widgetType)
    if not success then
        print("Failed to create " .. tostring(widgetType) .. ": " .. tostring(widget))
        return nil
    end

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "creating " .. widget.name)
    return widget.uniqueId
end

--- Called when the user deletes a widget in the explorer. The widget's children are deleted with it.
---@param uniqueId Uuid The unique ID of the widget to delete. The root cannot be deleted.
---@return boolean success Whether the widget was deleted.
function LoaderClass:deleteWidget(uniqueId)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = LoaderClass.findInstance(self.gui, uniqueId)
    if not widget then
        return false
    end

    local name = widget.name

    local snapshot = LoaderClass.snapshotInstance(self.gui)
    local success, errorMessage = pcall(widget.destroy, widget)
    if not success then
        print("Failed to delete " .. name .. ": " .. tostring(errorMessage))
        return false
    end

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "deleting " .. name)
    return true
end

--- Called when the editor needs to draw the selection over the render view.
---@param uniqueId Uuid The unique ID of the widget.
---@return { x: number, y: number, width: number, height: number }? bounds The rectangle the widget really got when it was drawn, in render target pixels, or nil if it was not drawn.
function LoaderClass:getWidgetBounds(uniqueId)
    if not self.gui then
        return nil
    end

    local widget = LoaderClass.findInstance(self.gui, uniqueId)
    if not widget then
        return nil
    end

    local path = {}
    if not getNamePath(self.gui, widget, path) then
        return nil
    end

    local x, y, width, height = self.gui.gui:getWidgetBounds(path)
    if not x then
        return nil
    end

    return {
        x = x,
        y = y,
        width = width,
        height = height
    }
end

--- Called when the user drops a widget in the explorer. Gives it a new parent and a place among the children of that parent.
---@param uniqueId Uuid The unique ID of the widget to move. The root cannot be moved.
---@param parentUniqueId Uuid The unique ID of the new parent. It cannot be the widget or one of its descendants.
---@param index integer The place of the widget in the children of the new parent once it moved, starting at 1. Clamped to the list.
---@return boolean success Whether the widget was moved.
function LoaderClass:moveWidget(uniqueId, parentUniqueId, index)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = LoaderClass.findInstance(self.gui, uniqueId)
    local parent = LoaderClass.findInstance(self.gui, parentUniqueId)
    if not widget or not parent then
        return false
    end

    local snapshot = LoaderClass.snapshotInstance(self.gui)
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

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "moving " .. widget.name)
    return true
end

--- Called when the user copies or cuts widgets. They wait, each with its descendants, to be pasted together.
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

        local widget = LoaderClass.findInstance(self.gui, uniqueId)
        if not widget then
            return false
        end

        clipboard[#clipboard + 1] = LoaderClass.snapshotInstance(widget)
    end

    self.clipboard = clipboard
    return true
end

--- Called when the user pastes. The copies are the last children of the parent and get new unique IDs. One undo step.
---@param parentUniqueId Uuid The unique ID of the widget that gets the copies.
---@return Uuid[]? uniqueIds The unique IDs of the copies, or nil if nothing was pasted.
function LoaderClass:pasteWidgets(parentUniqueId)
    if not self.gui or not self.clipboard then
        return nil
    end

    local parent = LoaderClass.findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = LoaderClass.snapshotInstance(self.gui)
    local success, copies = pcall(function()
        local created = {}

        for _, data in ipairs(self.clipboard) do
            local copy = LoaderClass.buildInstance(data, parent, false)
            copy.name = getFreeName(parent, data.propertyValues.name or copy.name)

            created[#created + 1] = copy
        end

        return created
    end)

    if not success then
        print("Failed to paste: " .. tostring(copies))

        self:restoreSnapshot(snapshot)
        return nil
    end

    local uniqueIds = {}
    for _, copy in ipairs(copies) do
        uniqueIds[#uniqueIds + 1] = copy.uniqueId
    end

    self:commitChange(snapshot)

    LoaderClass.renderAfter(self.gui, "pasting " .. #uniqueIds .. " widget(s)")
    return uniqueIds
end

--- Called when the user clicks the render view, to select what is drawn there.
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
        local nextInstance = nil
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