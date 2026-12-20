sm.regui.instanceManager = sm.regui.instanceManager or {
    idCounter = 50000,
    instanceClasses = {},
}

local function getCreateShorthand(key, requireParentable)
    if rawtype(key) ~= "string" then
        return nil
    end

    local className = key:match("^create(%u[%w_]*)$")
    if not className then
        return nil
    end

    local typeName = "ReGui." .. className
    local instanceClass = sm.regui.instanceManager.instanceClasses[typeName]
    if not instanceClass then
        return nil
    end

    if not instanceClass.creatable then
        return nil
    end

    if requireParentable and not instanceClass.parentable then
        return nil
    end

    return function(self)
        return self:createWidget(typeName)
    end
end

local InstanceClass = {}
InstanceClass.__index = function(self, key)
    local baseClass = rawget(self, "baseClass")
    if baseClass then
        return baseClass[key]
    end

    local member = InstanceClass[key]
    if member ~= nil then
        return member
    end

    return getCreateShorthand(key)
end

InstanceClass.__typeid = -1
InstanceClass.__type = "InstanceClass"
InstanceClass.__tostring = function (tbl)
    local metatable = getmetatable(tbl)
    if not metatable then
        return "{<InstanceClass>, id = ?}"
    end

    return "{<" .. metatable.__type .. ">, id = " .. metatable.__typeid .. "}"
end

local function newInstanceClass(typeId, typeName, baseClass)
    local data = {}
    data.propertyDefinitions = {}
    data.fieldDefinitions = {}
    data.methodDefinitions = {}

    data.typename = typeName
    data.baseClass = baseClass

    data.super = baseClass

    data.instanceMetatable = false
    data.creatable = true
    data.initialized = false

    if not baseClass then
        data.parentable = true
        data.childrenAllowed = true
        data.customPropertiesAllowed = true
    end

    local metatable = {}
    for key, value in pairs(InstanceClass) do
        if key:sub(1, 2) == "__" then
            metatable[key] = value
        end
    end

    metatable.__typeid = typeId

    return setmetatable(data, metatable)
end

function InstanceClass.getType(self)
    return self.typename
end

function InstanceClass.getTypeId(self)
    return getmetatable(self).__typeid
end

do
    local accessors = {
        { field = "displayName",                                                    setter = "setDisplayName"             },
        { field = "parentable",              getter = "isParentable",               setter = "setParentable"              },
        { field = "creatable",               getter = "isCreatable",                setter = "setCreatable"               },
        { field = "childrenAllowed",         getter = "areChildrenAllowed",         setter = "setChildrenAllowed"         },
        { field = "customPropertiesAllowed", getter = "areCustomPropertiesAllowed", setter = "setCustomPropertiesAllowed" },
        { field = "baseClass",               getter = "getBaseClass"                                                      }
    }

    for _, accessor in ipairs(accessors) do
        local field = accessor.field
        if accessor.getter then
            InstanceClass[accessor.getter] = function(self)
                return self[field]
            end
        end

        if accessor.setter then
            InstanceClass[accessor.setter] = function(self, value)
                self[field] = value
            end
        end
    end
end

local function humanizeName(name)
    local words = name:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
    return words:sub(1, 1):upper() .. words:sub(2)
end

function InstanceClass.getDisplayName(self)
    return rawget(self, "displayName") or humanizeName(self.typename:match("[^%.]+$"))
end

function InstanceClass.getCategory(self)
    return rawget(self, "category")
end

function InstanceClass.setCategory(self, category)
    if type(category) ~= "string" or category == "" then
        error("The category of " .. self.typename .. " has to be a name, not " .. tostring(category) .. ".", 2)
    end

    self.category = category
end

function InstanceClass:onRender(_, _, _)
    error(self.instanceClass.typename .. " onRender is unimplemented.", 2)
end

local function initializeClass(instanceClass)
    if instanceClass.initialized then
        return
    end

    instanceClass.initialized = true

    if instanceClass.baseClass then
        initializeClass(instanceClass.baseClass)
    end

    local onInit = rawget(instanceClass, "onInit")
    if onInit then
        onInit(instanceClass)
    end
end

function InstanceClass:defineField(name, typeName)
    table.insert(self.fieldDefinitions, {
        name = name,
        typeName = typeName
    })
end

--- The name of the getter or setter of a property: `get` and `Name` become `getName`.
---@param prefix "get"|"set"
---@param name string
---@return string
function sm.regui.instanceManager.getAccessorName(prefix, name)
    return prefix .. name:sub(1, 1):upper() .. name:sub(2)
end

local function inheritsFrom(instanceClass, typeName)
    while instanceClass do
        if instanceClass.typename == typeName then
            return true
        end

        instanceClass = instanceClass.baseClass
    end

    return false
end

sm.regui.instanceManager.InstanceClass = InstanceClass
sm.regui.instanceManager.initializeClass = initializeClass
sm.regui.instanceManager.inheritsFrom = inheritsFrom
sm.regui.instanceManager.humanizeName = humanizeName
sm.regui.instanceManager.getCreateShorthand = getCreateShorthand

-- Members --

-- BASE INSTANCE --

local INSTANCE_FIELDS = {
    instanceClass = true,
    propertyValues = true,
    changedProperties = true,
    customProperties = true,
    childList = true,
    isDestroyed = true,
    uniqueId = true
}

local INSTANCE_FIELD_META = {
    --- The class this instance was created from.
    { "instanceClass",    "InstanceClass"      },
    --- The raw property values.
    { "propertyValues",   "table<string, any>" },
    --- The raw custom properties.
    { "customProperties", "table<string, any>" },
    --- The raw list of children.
    { "childList",        "ReGui.Instance[]"   },
    --- The names of the properties that were set with their setters, each as `true`.
    { "changedProperties", "table<string, boolean>" },
    --- Where the layout of the parent placed the instance, with `x`, `y`, `width`, `height` and `visible`. The instance clears it when it renders.
    { "layoutPlacement",  "table|nil"          },
    --- Whether the instance is destroyed.
    { "isDestroyed",      "boolean"            },
    --- Identifies the instance, for the editor. Never changes and is not shared with a clone.
    { "uniqueId",         "Uuid"               }
}

local baseProperties = {}
local baseMembers = {}
local baseFunctionDefinitions = {}

local function isInstance(value)
    if rawtype(value) ~= "table" then
        return false
    end

    local metatable = getmetatable(value)
    return metatable ~= nil and metatable.__isInstance == true
end

local function checkInstance(funcName, instance)
    sm.regui.errorHandler.checkCallEnvironment(funcName, "client", nil, 4)
    sm.regui.errorHandler.checkArgumentCondition(funcName, isInstance(instance), 1, "Expected an instance.", 4)
end

local function checkPropertyValue(funcName, value, types)
    for _, typeName in ipairs(types) do
        if typeName == "ReGui.Instance" then
            if isInstance(value) then
                return
            end
        elseif type(value) == typeName then
            return
        end
    end

    sm.regui.errorHandler.checkArgumentType(funcName, value, 2, types, 4)
end

local function defineBaseProperty(definition)
    local name = definition.name
    local setter = definition.setter

    local getterName = sm.regui.instanceManager.getAccessorName("get", name)
    local setterName = sm.regui.instanceManager.getAccessorName("set", name)

    local function getterFunc(instance)
        checkInstance(getterName, instance)

        return instance.propertyValues[name]
    end

    local function setterFunc(instance, value)
        checkInstance(setterName, instance)
        checkPropertyValue(setterName, value, definition.types)

        return setter(instance, value)
    end

    baseMembers[getterName] = getterFunc
    baseMembers[setterName] = setterFunc

    baseProperties[name] = {
        get = getterFunc,
        set = setterFunc,
        types = definition.types
    }
end

local function defineBaseFunction(definition)
    local name = definition.name
    local parameters = definition.parameters or {}
    local func = definition.func

    local instanceParameters = {}
    local runtimeTypes = {}
    for index, parameter in ipairs(parameters) do
        local optional = parameter[1]:sub(-1) == "?"
        if parameter[2] == "ReGui.Instance" then
            instanceParameters[index] = optional and "optional" or "required"
        else
            runtimeTypes[index] = sm.regui.metaGenerator.getRuntimeTypes(parameter[2], optional)
        end
    end

    baseFunctionDefinitions[name] = definition

    baseMembers[name] = function(instance, ...)
        checkInstance(name, instance)

        local arguments = { ... }
        for index in ipairs(parameters) do
            local argument = arguments[index]
            if instanceParameters[index] then
                local isValid = isInstance(argument) or (instanceParameters[index] == "optional" and argument == nil)
                sm.regui.errorHandler.checkArgumentCondition(name, isValid, index + 1, "Expected an instance.", 3)
            elseif runtimeTypes[index] then
                sm.regui.errorHandler.checkArgumentType(name, argument, index + 1, runtimeTypes[index], 3)
            end
        end

        return func(instance, ...)
    end
end

local function removeChild(parent, child)
    for index, other in ipairs(parent.childList) do
        if other == child then
            table.remove(parent.childList, index)
            return
        end
    end
end

local function findChild(instance, recursive, matches)
    for _, child in ipairs(instance.childList) do
        if matches(child) then
            return child
        end
    end

    if recursive then
        for _, child in ipairs(instance.childList) do
            local found = findChild(child, recursive, matches)
            if found then
                return found
            end
        end
    end

    return nil
end

local function addDescendants(instance, output)
    for _, child in ipairs(instance.childList) do
        output[#output + 1] = child

        addDescendants(child, output)
    end

    return output
end

local function isDescendant(instance, ancestor)
    local parent = instance.propertyValues.parent
    while parent do
        if parent == ancestor then
            return true
        end

        parent = parent.propertyValues.parent
    end

    return false
end

--- The name of the instance.
defineBaseProperty({
    name = "name",
    types = { "string" },
    setter = function(instance, name)
        instance.propertyValues.name = name
    end
})

--- The parent of the instance.
---@setter Throws if the instance or the new parent is destroyed, if the class is not parentable,
---  or if the parent is the instance itself or one of its descendants.
defineBaseProperty({
    name = "parent",
    types = { "ReGui.Instance", "nil" },
    setter = function(instance, parent)
        local oldParent = instance.propertyValues.parent
        if parent == oldParent then
            return
        end

        if parent then
            sm.regui.errorHandler.checkArgumentCondition("setParent", not instance.isDestroyed, 1, "The instance is destroyed.", 3)
            sm.regui.errorHandler.checkArgumentCondition("setParent", not parent.isDestroyed, 2, "The parent is destroyed.", 3)

            sm.regui.errorHandler.checkArgumentCondition("setParent", instance.instanceClass.parentable, 1, "Instances of '" .. instance.instanceClass.typename .. "' cannot be parented.", 3)
            sm.regui.errorHandler.checkArgumentCondition("setParent", parent ~= instance and not isDescendant(parent, instance), 2, "An instance cannot be parented to itself or to its descendant.", 3)
            sm.regui.errorHandler.checkArgumentCondition("setParent", parent.instanceClass.childrenAllowed, 2, "Instances of '" .. parent.instanceClass.typename .. "' cannot have children.", 3)

            local canBeChildOf = instance.instanceClass.canBeChildOf
            if canBeChildOf then
                local isAccepted, reason = canBeChildOf(instance, parent)
                sm.regui.errorHandler.checkArgumentCondition("setParent", isAccepted, 2, reason or "The parent does not accept this instance.", 3)
            end
        end

        if oldParent then
            removeChild(oldParent, instance)
        end

        if parent then
            table.insert(parent.childList, instance)
        end

        instance.propertyValues.parent = parent
    end
})

sm.regui.instanceManager.INSTANCE_FIELDS = INSTANCE_FIELDS
sm.regui.instanceManager.instanceFieldMeta = INSTANCE_FIELD_META

sm.regui.instanceManager.baseProperties = baseProperties
sm.regui.instanceManager.baseMembers = baseMembers
sm.regui.instanceManager.baseFunctionDefinitions = baseFunctionDefinitions

sm.regui.instanceManager.defineBaseFunction = defineBaseFunction
sm.regui.instanceManager.findChild = findChild
sm.regui.instanceManager.addDescendants = addDescendants
sm.regui.instanceManager.isDescendant = isDescendant

-- Functions --

--- Creates a child of any instance class. Throws if the instance is destroyed, or if the class is unknown or cannot be created.
---@arg typeName Defaults to `ReGui.Frame`.
defineBaseFunction({
    name = "createWidget",
    parameters = {
        { "typeName?", "string" }
    },
    returnType = "ReGui.Instance",
    func = function(instance, typeName)
        sm.regui.errorHandler.checkArgumentCondition("createWidget", not instance.isDestroyed, 1, "The instance is destroyed.", 3)

        local child = sm.regui.instanceManager.createInstance(typeName or "ReGui.Frame", 4)
        child:setParent(instance)

        return child
    end
})

local function copyTree(instance, copies)
    local copy = instance.instanceClass:createInstance()
    copies[instance] = copy

    for _, child in ipairs(instance.childList) do
        copyTree(child, copies):setParent(copy)
    end

    return copy
end

--- Copies the instance and its descendants. Properties that refer to an instance inside the copied tree refer to its copy.
defineBaseFunction({
    name = "clone",
    returnType = "ReGui.Instance",

    func = function(instance)
        local copies = {}
        local clone = copyTree(instance, copies)

        for original, copy in pairs(copies) do
            for name, value in pairs(original.propertyValues) do
                if name ~= "parent" then
                    copy.propertyValues[name] = copies[value] or value
                end
            end

            for name in pairs(original.changedProperties) do
                copy.changedProperties[name] = true
            end

            for name, value in pairs(original.customProperties) do
                copy.customProperties[name] = copies[value] or value
            end
        end

        return clone
    end
})

--- Sets a property that is written into the layout as it is, for what the instance has no property of its own for.
--- A property that the layout already has is not replaced. A nil value removes the custom property.
--- Throws if the class does not allow custom properties.
defineBaseFunction({
    name = "setCustomProperty",
    parameters = {
        { "name", "string" },
        { "value", "any" }
    },

    func = function(instance, name, value)
        sm.regui.errorHandler.checkArgumentCondition("setCustomProperty", instance.instanceClass.customPropertiesAllowed, 1, "Custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 3)
        instance.customProperties[name] = value
    end
})

--- Returns a custom property, or nil if it is not set.
--- Throws if the class does not allow custom properties.
defineBaseFunction({
    name = "getCustomProperty",
    parameters = {
        { "name", "string" }
    },

    returnType = "any",

    func = function(instance, name)
        sm.regui.errorHandler.checkArgumentCondition("getCustomProperty", instance.instanceClass.customPropertiesAllowed, 1, "Custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 3)

        return instance.customProperties[name]
    end
})

--- Returns a copy of the list of children.
defineBaseFunction({
    name = "getChildren",
    returnType = "ReGui.Instance[]",

    func = function(instance)
        local children = {}
        for index, child in ipairs(instance.childList) do
            children[index] = child
        end

        return children
    end
})

--- Returns every descendant, depth first.
defineBaseFunction({
    name = "getDescendants",
    returnType = "ReGui.Instance[]",

    func = function(instance)
        return addDescendants(instance, {})
    end
})

--- Returns the first child with this name. Searches every descendant if `recursive` is true.
defineBaseFunction({
    name = "findFirstChild",
    parameters = {
        { "name", "string" },
        { "recursive?", "boolean" }
    },
    returnType = "ReGui.Instance|nil",

    func = function(instance, name, recursive)
        return findChild(instance, recursive, function(child)
            return child.propertyValues.name == name
        end)
    end
})

--- Matches the exact class name, not the classes that inherit from it.
defineBaseFunction({
    name = "findFirstChildOfType",
    parameters = {
        { "typeName", "string" },
        { "recursive?", "boolean" }
    },
    returnType = "ReGui.Instance|nil",

    func = function(instance, typeName, recursive)
        return findChild(instance, recursive, function(child)
            return child.__type == typeName
        end)
    end
})

--- Returns the closest ancestor with this name.
defineBaseFunction({
    name = "findFirstAncestor",
    parameters = {
        { "name", "string" }
    },
    returnType = "ReGui.Instance|nil",

    func = function(instance, name)
        local parent = instance.propertyValues.parent
        while parent and parent.propertyValues.name ~= name do
            parent = parent.propertyValues.parent
        end

        return parent
    end
})

--- Whether the instance is below `ancestor` in the tree.
defineBaseFunction({
    name = "isDescendantOf",
    parameters = {
        { "ancestor", "ReGui.Instance" }
    },
    returnType = "boolean",

    func = function(instance, ancestor)
        return isDescendant(instance, ancestor)
    end
})

--- Whether the instance is above `descendant` in the tree.
defineBaseFunction({
    name = "isAncestorOf",
    parameters = {
        { "descendant", "ReGui.Instance" }
    },
    returnType = "boolean",

    func = function(instance, descendant)
        return isDescendant(descendant, instance)
    end
})

--- Whether the instance's class is `typeName` or inherits from it.
defineBaseFunction({
    name = "isA",
    parameters = {
        { "typeName", "string" }
    },
    returnType = "boolean",

    func = function(instance, typeName)
        return typeName == "ReGui.Instance" or inheritsFrom(instance.instanceClass, typeName)
    end
})

--- Returns the names of the ancestors and the instance, joined by dots.
defineBaseFunction({
    name = "getFullName",
    returnType = "string",

    func = function(instance)
        local fullName = instance.propertyValues.name
        local parent = instance.propertyValues.parent
        while parent do
            fullName = parent.propertyValues.name .. "." .. fullName
            parent = parent.propertyValues.parent
        end

        return fullName
    end
})

--- Renders the instance and its descendants as a JsonGui layout, and draws it if the instance has a gui.
--- Throws if the instance is destroyed.
---@arg force Apply every property again, even where the layout did not change. False when left out.
defineBaseFunction({
    name = "render",
    parameters = {
        { "force?", "boolean" }
    },
    returnType = "table",

    func = function(instance, force)
        sm.regui.errorHandler.checkArgumentCondition("render", not instance.isDestroyed, 1, "The instance is destroyed.", 3)

        local viewWidth, viewHeight = sm.regui.getViewSize()
        local layout = instance.instanceClass.onRender(instance, viewWidth, viewHeight, true)
        if instance.gui then
            instance.gui:render(layout, force == true)
        end

        return layout
    end
})

--- Destroys the children, removes the parent and closes the gui if there is one.
defineBaseFunction({
    name = "destroy",

    func = function(instance)
        instance:clearAllChildren()
        instance:setParent(nil)
        if instance.gui then
            instance.gui:close()
            instance.gui = nil
        end

        instance.isDestroyed = true
    end
})

--- Destroys every child.
defineBaseFunction({
    name = "clearAllChildren",

    func = function(instance)
        for _, child in ipairs(instance:getChildren()) do
            child:destroy()
        end
    end
})
-- Definitions --

function InstanceClass:defineProperty(name, types, displayName)
    sm.regui.errorHandler.checkArgumentCondition("defineProperty", name:match("^%l") ~= nil, 2, "The name '" .. name .. "' must be camelCase, starting with a lowercase letter.", 3)

    local isReserved = false
    if INSTANCE_FIELDS[name] or baseProperties[name] ~= nil or baseMembers[name] ~= nil then
        isReserved = true
    else
        local getterName = sm.regui.instanceManager.getAccessorName("get", name)
        local setterName = sm.regui.instanceManager.getAccessorName("set", name)

        if baseMembers[getterName] ~= nil or baseMembers[setterName] ~= nil then
            isReserved = true
        end
    end

    sm.regui.errorHandler.checkArgumentCondition("defineProperty", not isReserved, 2, "The name '" .. name .. "' is used by every instance.", 3)

    local ancestor = self.baseClass
    while ancestor do
        sm.regui.errorHandler.checkArgumentCondition("defineProperty", ancestor.propertyDefinitions[name] == nil, 2, "The name '" .. name .. "' is already defined by '" .. ancestor.typename .. "'.", 3)

        ancestor = ancestor.baseClass
    end

    self.propertyDefinitions[name] = {
        types = types,
        displayName = displayName or humanizeName(name),
        options = nil
    }

    self.instanceMetatable = false

    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

--- Restricts a string property to a fixed list of values; the editor shows it as a drop-down.
function InstanceClass:setPropertyOptions(name, options)
    local definition = self.propertyDefinitions[name]
    sm.regui.errorHandler.checkArgumentCondition("setPropertyOptions", definition ~= nil, 2, "The property '" .. tostring(name) .. "' is not defined by '" .. self.typename .. "'.", 3)
    sm.regui.errorHandler.checkArgumentCondition("setPropertyOptions", type(options) == "table" and #options > 0, 3, "The options must be a non-empty array of strings.", 3)

    definition.options = options

    self.instanceMetatable = false

    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

--- Lets the editor pick the value of a string property from files: a button next to the text field, and a drop target. `kind` says what is picked; the editor knows "video" (a `.revideo` folder, or a video file that it converts first).
function InstanceClass:setPropertyPicker(name, kind)
    local definition = self.propertyDefinitions[name]
    sm.regui.errorHandler.checkArgumentCondition("setPropertyPicker", definition ~= nil, 2, "The property '" .. tostring(name) .. "' is not defined by '" .. self.typename .. "'.", 3)
    sm.regui.errorHandler.checkArgumentCondition("setPropertyPicker", type(kind) == "string" and kind ~= "", 3, "The kind of the picker has to be a string.", 3)

    definition.picker = kind

    self.instanceMetatable = false

    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

--- Gives a number property a range: the editor shows a slider next to the number field. A value outside the range can still be typed and set.
--- The maximum can be the name of another number property of the class, and the slider then goes up to that property's value on each widget.
function InstanceClass:setPropertyRange(name, minimum, maximum)
    local definition = self.propertyDefinitions[name]
    sm.regui.errorHandler.checkArgumentCondition("setPropertyRange", definition ~= nil, 2, "The property '" .. tostring(name) .. "' is not defined by '" .. self.typename .. "'.", 3)
    sm.regui.errorHandler.checkArgumentCondition("setPropertyRange", type(minimum) == "number" and (type(maximum) == "string" or (type(maximum) == "number" and minimum < maximum)), 3, "The range has to be a minimum and a larger maximum, or the name of a property for the maximum.", 3)

    definition.range = { minimum, maximum }

    self.instanceMetatable = false

    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

function InstanceClass:defineMethod(name, func, returnType, parameters)
    sm.regui.errorHandler.checkArgumentCondition("defineMethod", name:match("^%l") ~= nil, 2, "The name '" .. name .. "' must be camelCase, starting with a lowercase letter.", 3)
    sm.regui.errorHandler.checkArgumentCondition("defineMethod", not (INSTANCE_FIELDS[name] or baseProperties[name] or baseMembers[name]), 2, "The name '" .. name .. "' is used by every instance.", 3)

    self.methodDefinitions[name] = {
        func = func,
        returnType = returnType,
        parameters = parameters
    }

    self.instanceMetatable = false

    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end
-- Metatable --

function sm.regui.instanceManager.createInstanceMetatable(instanceClass)
    local typeName = instanceClass.typename

    local members = {}
    members.__type = typeName

    local properties = {}
    copyTableData(baseProperties, properties)
    copyTableData(baseMembers, members)

    local propertyDefinitions = {}
    local ancestor = instanceClass
    while ancestor do
        for name, definition in pairs(ancestor.propertyDefinitions) do
            if propertyDefinitions[name] == nil then
                propertyDefinitions[name] = definition
            end
        end

        ancestor = ancestor.baseClass
    end

    for name, definition in pairs(propertyDefinitions) do
        local getterName = sm.regui.instanceManager.getAccessorName("get", name)
        local setterName = sm.regui.instanceManager.getAccessorName("set", name)

        local function getterFunc(instance)
            sm.regui.errorHandler.checkCallEnvironment(getterName, "client", nil, 3)
            sm.regui.errorHandler.checkSelfType(getterName, instance, typeName, 3)

            return instance.propertyValues[name]
        end

        local function setterFunc(instance, value)
            sm.regui.errorHandler.checkCallEnvironment(setterName, "client", nil, 3)
            sm.regui.errorHandler.checkSelfType(setterName, instance, typeName, 3)

            local valueType = type(value)
            local options = definition.options
            if options and valueType == "string" then
                local found = false
                for _, option in ipairs(options) do
                    if option == value then
                        found = true
                        break
                    end
                end

                sm.regui.errorHandler.checkArgumentCondition(setterName, found, 2, name .. " must be one of: " .. table.concat(options, ", ") .. ".", 3)
            end

            for _, expectedType in ipairs(definition.types) do
                if expectedType ~= "integer" and expectedType == valueType then
                    instance.propertyValues[name] = value
                    instance.changedProperties[name] = true

                    return
                end
            end

            sm.regui.errorHandler.checkArgumentType(setterName, value, 2, definition.types, 3)

            instance.propertyValues[name] = value
            instance.changedProperties[name] = true
        end

        members[getterName] = getterFunc
        members[setterName] = setterFunc

        properties[name] = {
            get = getterFunc,
            set = setterFunc
        }
    end

    local ancestorClass = instanceClass
    while ancestorClass do
        for name, definition in pairs(ancestorClass.methodDefinitions) do
            if members[name] == nil then
                members[name] = definition.func
            end
        end

        ancestorClass = ancestorClass.baseClass
    end

    return {
        __type = typeName,
        __typeid = instanceClass:getTypeId(),

        __isInstance = true,

        __tostring = InstanceClass.__tostring,

        __index = function(instance, key)
            local property = properties[key]
            if property then
                return property.get(instance)
            end

            local member = members[key]
            if member ~= nil then
                return member
            end

            return getCreateShorthand(key, true)
        end,

        __newindex = function(instance, key, value)
            local property = properties[key]
            if property then
                return property.set(instance, value)
            end

            rawset(instance, key, value)
        end
    }
end

local nextNameNumbers = {}

function InstanceClass:createInstance()
    initializeClass(self)

    if not self.instanceMetatable then
        self.instanceMetatable = sm.regui.instanceManager.createInstanceMetatable(self)
    end

    local className = self.typename:match("[^%.]+$")
    local nameNumber = (nextNameNumbers[className] or 0) + 1
    nextNameNumbers[className] = nameNumber

    local instance = setmetatable({
        instanceClass = self,
        propertyValues = {
            name = className .. nameNumber
        },

        changedProperties = {},
        customProperties = {},
        childList = {},
        isDestroyed = false,
        uniqueId = sm.uuid.generateRandom()
    }, self.instanceMetatable)

    self.onCreate(instance)

    return instance
end

function InstanceClass:onCreate()
    -- Implemented by subclasses
end

function InstanceClass:onInit()
    -- Implemented by subclasses
end

function InstanceClass:createWidget(typeName)
    return sm.regui.instanceManager.createInstance(typeName or "ReGui.Frame")
end

---@param name string
---@param baseTypeName? string The type name of the class to inherit from
---@return InstanceClass
function sm.regui.instanceManager.defineInstanceClass(name, baseTypeName)
    local namespace, className = name:match("^(.-)%.([^%.]+)$")
    sm.regui.errorHandler.checkArgumentCondition("defineInstanceClass", namespace ~= nil, 1, "Invalid namespace name. Must be in the format 'Namespace.ClassName'.", 3)
    sm.regui.errorHandler.checkArgumentCondition("defineInstanceClass", className ~= nil, 1, "Invalid class name. Must be in the format 'Namespace.ClassName'.", 3)

    if REGUI_CONFIGURATION_INITIALIZED and not REGUI_CONFIGURATION_DEBUG then
        sm.regui.errorHandler.checkArgumentCondition("defineInstanceClass", namespace ~= "ReGui", 1, "Invalid namespace name. Cannot use a reserved namespace name.", 3)
    end

    local baseClass = nil
    if baseTypeName ~= nil then
        baseClass = sm.regui.instanceManager.instanceClasses[baseTypeName]
        sm.regui.errorHandler.checkArgumentCondition("defineInstanceClass", baseClass ~= nil, 3, "Unknown instance class '" .. baseTypeName .. "'.", 3)
    end

    local typeid = sm.regui.instanceManager.idCounter
    sm.regui.instanceManager.idCounter = sm.regui.instanceManager.idCounter + 1

    local self = newInstanceClass(typeid, name, baseClass)
    self.modId = getRunningModId()

    -- A class that is defined again, by a hot reload, stays in the category the widget set gave it.
    local previous = sm.regui.instanceManager.instanceClasses[name]
    if previous then
        self.category = rawget(previous, "category")
    end

    sm.regui.instanceManager.instanceClasses[name] = self

    print("Defined instance class: " .. name .. " (typeid: " .. typeid .. ")")
    return self
end

--- The names of the classes of other mods that inherit from a class of this mod. While there are some, the mod cannot be unloaded.
---@param modId string
---@return string[]
function sm.regui.instanceManager.findDependents(modId)
    local dependents = {}

    for name, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if instanceClass.modId ~= modId then
            local base = instanceClass.baseClass
            while base do
                if base.modId == modId then
                    dependents[#dependents + 1] = name
                    break
                end

                base = base.baseClass
            end
        end
    end

    table.sort(dependents)
    return dependents
end

--- Forgets everything a mod defined: its instance classes, its types and namespaces for the meta, and its description files.
---@param modId string
function sm.regui.instanceManager.unloadMod(modId)
    local dependents = sm.regui.instanceManager.findDependents(modId)
    if #dependents > 0 then
        error("The mod " .. modId .. " cannot be unloaded: " .. table.concat(dependents, ", ") .. " inherit from its classes.", 2)
    end

    for name, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        if instanceClass.modId == modId then
            sm.regui.instanceManager.instanceClasses[name] = nil
        end
    end

    sm.regui.metaGenerator.removeMod(modId)
    sm.regui.metaGenerator.removeDescriptions(modId)
    sm.regui.widgetLoader.forget(modId)
end

function sm.regui.instanceManager.createInstance(typeName, level)
    level = level or 3

    sm.regui.errorHandler.checkArgumentType("createInstance", typeName, 1, "string", level)

    local instanceClass = sm.regui.instanceManager.instanceClasses[typeName]
    sm.regui.errorHandler.checkArgumentCondition("createInstance", instanceClass ~= nil, 1, "Unknown instance class '" .. typeName .. "'.", level)
    sm.regui.errorHandler.checkArgumentCondition("createInstance", instanceClass.creatable, 1, "Instances of '" .. typeName .. "' cannot be created.", level)

    return instanceClass:createInstance()
end

-- PUBLIC API --

sm.regui.instances = {}

function sm.regui.instances.defineInstanceClass(name, baseTypeName)
    return sm.regui.instanceManager.defineInstanceClass(name, baseTypeName)
end

function sm.regui.instances.createInstance(typeName)
    if typeName == nil then
        typeName = "ReGui.Frame"
    end

    return sm.regui.instanceManager.createInstance(typeName)
end

function sm.regui.instances.getInstanceClass(typeName)
    local instanceClass = sm.regui.instanceManager.instanceClasses[typeName]
    sm.regui.errorHandler.checkArgumentCondition("getInstanceClass", instanceClass ~= nil, 1, "Unknown instance class '" .. typeName .. "'.", 3)

    return instanceClass
end

function sm.regui.instances.getInstanceClasses()
    local classes = {}
    copyTableData(sm.regui.instanceManager.instanceClasses, classes)

    -- A class sets its flags, like `creatable`, in `onInit`, so the caller must see them after it ran.
    for _, instanceClass in pairs(classes) do
        initializeClass(instanceClass)
    end

    return classes
end


dofile("$CONTENT_DATA/Scripts/Meta/InstanceMeta.lua")
