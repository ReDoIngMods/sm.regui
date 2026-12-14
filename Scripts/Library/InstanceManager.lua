local DEFAULT_NAMESPACE = "ReGui"
local DEFAULT_TYPE_NAME = DEFAULT_NAMESPACE .. ".Frame"
local BASE_TYPE_NAME = "ReGui.Instance"
local getSortedNames
local getAccessorName

local function getCreateShorthand(key, requireParentable)
    if rawtype(key) ~= "string" then
        return nil
    end

    local className = key:match("^create(%u[%w_]*)$")
    if not className then
        return nil
    end

    local typeName = DEFAULT_NAMESPACE .. "." .. className
    local instanceClass = InstanceManager.instanceClasses[typeName]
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
    return "{<" .. metatable.__type .. ">, id = " .. metatable.__typeid .. "}"
end

local function newInstanceClass(typeId, typeName, baseClass)
    local data = {}
    data.propertyDefinitions = {}
    data.fieldDefinitions = {}
    data.methodDefinitions = {}
    data.typename = typeName
    data.description = ""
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

function InstanceClass.getDescription(self)
    return self.description
end

function InstanceClass.setDescription(self, description)
    self.description = description
end

---Writes a camelCase or PascalCase name in words: `anchorPoint` becomes `Anchor Point`.
local function humanize(name)
    local words = name:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
    return words:sub(1, 1):upper() .. words:sub(2)
end

function InstanceClass.getDisplayName(self)
    return rawget(self, "displayName") or humanize(self.typename:match("[^%.]+$"))
end

function InstanceClass.setDisplayName(self, displayName)
    self.displayName = displayName
end

function InstanceClass.isParentable(self)
    return self.parentable
end

function InstanceClass.setParentable(self, parentable)
    self.parentable = parentable
end

function InstanceClass.isCreatable(self)
    return self.creatable
end

function InstanceClass.setCreatable(self, creatable)
    self.creatable = creatable
end

function InstanceClass.areChildrenAllowed(self)
    return self.childrenAllowed
end

function InstanceClass.setChildrenAllowed(self, allowed)
    self.childrenAllowed = allowed
end

function InstanceClass.areCustomPropertiesAllowed(self)
    return self.customPropertiesAllowed
end

function InstanceClass.setCustomPropertiesAllowed(self, allowed)
    self.customPropertiesAllowed = allowed
end

function InstanceClass.getBaseClass(self)
    return self.baseClass
end

function InstanceClass:onRender(parentWidth, parentHeight, isRoot)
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

local appendDescription = MetaGenerator.appendDescription

function InstanceClass:defineField(name, typeName, description)
    table.insert(self.fieldDefinitions, { name = name, typeName = typeName, description = description })
end

function InstanceClass:generateMeta()
    initializeClass(self)

    local lines = {}
    appendDescription(lines, self.description)
    if not self.creatable then
        table.insert(lines, "---Not creatable.")
    end

    local classLine = "---@class " .. self.typename
    if self.typename ~= BASE_TYPE_NAME then
        local baseTypeName = self.baseClass and self.baseClass.typename or BASE_TYPE_NAME
        classLine = classLine .. " : " .. baseTypeName
    end
    table.insert(lines, classLine)

    local propertyNames = getSortedNames(self.propertyDefinitions)
    for _, name in ipairs(propertyNames) do
        local definition = self.propertyDefinitions[name]
        local types = MetaGenerator.formatTypes(definition.types)
        local field = "---@field " .. name .. " " .. types
        if definition.description ~= "" then
            field = field .. " " .. definition.description
        end

        table.insert(lines, field)
    end

    for _, field in ipairs(self.fieldDefinitions) do
        table.insert(lines, "---@field " .. field.name .. " " .. field.typeName .. " " .. field.description)
    end

    local variableName = self.typename:gsub("%.", "_")
    table.insert(lines, "local " .. variableName .. " = {}")

    local function appendFunction(returnType, name, parameters)
        MetaGenerator.appendFunction(lines, variableName, {
            name = name,
            parameters = parameters,
            returnType = returnType
        })
    end

    for _, name in ipairs(propertyNames) do
        local types = MetaGenerator.formatTypes(self.propertyDefinitions[name].types)

        appendFunction(types, getAccessorName("get", name), {})
        appendFunction(nil, getAccessorName("set", name), { { "value", types } })
    end

    for _, name in ipairs(getSortedNames(self.methodDefinitions)) do
        local definition = self.methodDefinitions[name]
        MetaGenerator.appendFunction(lines, variableName, {
            name = name,
            description = definition.description,
            returnType = definition.returnType
        })
    end

    return table.concat(lines, "\n")
end

getAccessorName = function(prefix, name)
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

-- BASE INSTANCE --

local INSTANCE_FIELDS = { instanceClass = true, propertyValues = true, changedProperties = true, customProperties = true, childList = true, isDestroyed = true, uniqueId = true }

local INSTANCE_FIELD_META = {
    { "instanceClass", "InstanceClass", "The class this instance was created from." },
    { "propertyValues", "table<string, any>", "The raw property values." },
    { "customProperties", "table<string, any>", "The raw custom properties." },
    { "childList", BASE_TYPE_NAME .. "[]", "The raw list of children." },
    { "isDestroyed", "boolean", "Whether the instance is destroyed." },
    { "uniqueId", "Uuid", "Identifies the instance, for the editor. Never changes and is not shared with a clone." }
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
    ErrorHandler.checkEnvironment(funcName, "client", nil, 4)
    ErrorHandler.checkCondition(funcName, isInstance(instance), 1, "Expected an instance.", 4)
end

local function checkPropertyValue(funcName, value, types)
    for _, typeName in ipairs(types) do
        if typeName == BASE_TYPE_NAME then
            if isInstance(value) then
                return
            end
        elseif type(value) == typeName then
            return
        end
    end

    ErrorHandler.checkArgument(funcName, value, 2, types, 4)
end

local function defineBaseProperty(definition)
    local name = definition.name
    local setter = definition.setter
    local getterName = getAccessorName("get", name)
    local setterName = getAccessorName("set", name)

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
        types = definition.types,
        description = definition.description,
        setterDescription = definition.setterDescription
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
        if parameter[2] == BASE_TYPE_NAME then
            instanceParameters[index] = optional and "optional" or "required"
        else
            runtimeTypes[index] = MetaGenerator.getRuntimeTypes(parameter[2], optional)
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
                ErrorHandler.checkCondition(name, isValid, index + 1, "Expected an instance.", 3)
            elseif runtimeTypes[index] then
                ErrorHandler.checkArgument(name, argument, index + 1, runtimeTypes[index], 3)
            end
        end

        return func(instance, ...)
    end
end

local function removeChild(parent, child)
    for i, other in ipairs(parent.childList) do
        if other == child then
            table.remove(parent.childList, i)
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

defineBaseProperty({
    name = "name",
    types = { "string" },
    description = "The name of the instance.",
    setter = function(instance, name)
        instance.propertyValues.name = name
    end
})

defineBaseProperty({
    name = "parent",
    types = { BASE_TYPE_NAME, "nil" },
    description = "The parent of the instance.",
    setterDescription = "Throws if the instance or the new parent is destroyed, if the class is not parentable,\n"
        .. "or if the parent is the instance itself or one of its descendants.",
    setter = function(instance, parent)
        local oldParent = instance.propertyValues.parent
        if parent == oldParent then
            return
        end

        if parent then
            ErrorHandler.checkCondition("setParent", not instance.isDestroyed, 1, "The instance is destroyed.", 3)
            ErrorHandler.checkCondition("setParent", not parent.isDestroyed, 2, "The parent is destroyed.", 3)
            ErrorHandler.checkCondition("setParent", instance.instanceClass.parentable, 1,
                "Instances of '" .. instance.instanceClass.typename .. "' cannot be parented.", 3)
            ErrorHandler.checkCondition("setParent", parent ~= instance and not isDescendant(parent, instance), 2,
                "An instance cannot be parented to itself or to its descendant.", 3)
            ErrorHandler.checkCondition("setParent", parent.instanceClass.childrenAllowed, 2,
                "Instances of '" .. parent.instanceClass.typename .. "' cannot have children.", 3)

            local canBeChildOf = instance.instanceClass.canBeChildOf
            if canBeChildOf then
                local isAccepted, reason = canBeChildOf(instance, parent)
                ErrorHandler.checkCondition("setParent", isAccepted, 2,
                    reason or "The parent does not accept this instance.", 3)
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

defineBaseFunction({
    name = "createWidget",
    description = "Creates a child of any instance class. Throws if the instance is destroyed, or if the class is unknown or cannot be created.",
    parameters = { { "typeName?", "string", "Defaults to `" .. DEFAULT_TYPE_NAME .. "`." } },
    returnType = BASE_TYPE_NAME,
    func = function(instance, typeName)
        ErrorHandler.checkCondition("createWidget", not instance.isDestroyed, 1, "The instance is destroyed.", 3)

        local child = InstanceManager.createInstance(typeName or DEFAULT_TYPE_NAME, 4)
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

defineBaseFunction({
    name = "clone",
    description = "Copies the instance and its descendants. Properties that refer to an instance inside the copied tree refer to its copy.",
    returnType = BASE_TYPE_NAME,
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

defineBaseFunction({
    name = "setCustomProperty",
    description = "Sets a property that is written into the layout as it is, for what the instance has no property of its own for.\n"
        .. "A property that the layout already has is not replaced. A nil value removes the custom property.\n"
        .. "Throws if the class does not allow custom properties.",
    parameters = { { "name", "string" }, { "value", "any" } },
    func = function(instance, name, value)
        ErrorHandler.checkCondition("setCustomProperty", instance.instanceClass.customPropertiesAllowed, 1,
            "Custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 3)

        instance.customProperties[name] = value
    end
})

defineBaseFunction({
    name = "getCustomProperty",
    description = "Returns a custom property, or nil if it is not set.\n"
        .. "Throws if the class does not allow custom properties.",
    parameters = { { "name", "string" } },
    returnType = "any",
    func = function(instance, name)
        ErrorHandler.checkCondition("getCustomProperty", instance.instanceClass.customPropertiesAllowed, 1,
            "Custom properties are not allowed for '" .. instance.instanceClass.typename .. "'.", 3)

        return instance.customProperties[name]
    end
})

defineBaseFunction({
    name = "getChildren",
    description = "Returns a copy of the list of children.",
    returnType = BASE_TYPE_NAME .. "[]",
    func = function(instance)
        local children = {}
        for index, child in ipairs(instance.childList) do
            children[index] = child
        end

        return children
    end
})

defineBaseFunction({
    name = "getDescendants",
    description = "Returns every descendant, depth first.",
    returnType = BASE_TYPE_NAME .. "[]",
    func = function(instance)
        return addDescendants(instance, {})
    end
})

defineBaseFunction({
    name = "findFirstChild",
    description = "Returns the first child with this name. Searches every descendant if `recursive` is true.",
    parameters = { { "name", "string" }, { "recursive?", "boolean" } },
    returnType = BASE_TYPE_NAME .. "|nil",
    func = function(instance, name, recursive)
        return findChild(instance, recursive, function(child)
            return child.propertyValues.name == name
        end)
    end
})

defineBaseFunction({
    name = "findFirstChildOfType",
    description = "Matches the exact class name, not the classes that inherit from it.",
    parameters = { { "typeName", "string" }, { "recursive?", "boolean" } },
    returnType = BASE_TYPE_NAME .. "|nil",
    func = function(instance, typeName, recursive)
        return findChild(instance, recursive, function(child)
            return child.__type == typeName
        end)
    end
})

defineBaseFunction({
    name = "findFirstAncestor",
    description = "Returns the closest ancestor with this name.",
    parameters = { { "name", "string" } },
    returnType = BASE_TYPE_NAME .. "|nil",
    func = function(instance, name)
        local parent = instance.propertyValues.parent
        while parent and parent.propertyValues.name ~= name do
            parent = parent.propertyValues.parent
        end

        return parent
    end
})

defineBaseFunction({
    name = "isDescendantOf",
    description = "Whether the instance is below `ancestor` in the tree.",
    parameters = { { "ancestor", BASE_TYPE_NAME } },
    returnType = "boolean",
    func = function(instance, ancestor)
        return isDescendant(instance, ancestor)
    end
})

defineBaseFunction({
    name = "isAncestorOf",
    description = "Whether the instance is above `descendant` in the tree.",
    parameters = { { "descendant", BASE_TYPE_NAME } },
    returnType = "boolean",
    func = function(instance, descendant)
        return isDescendant(descendant, instance)
    end
})

defineBaseFunction({
    name = "isA",
    description = "Whether the instance's class is `typeName` or inherits from it.",
    parameters = { { "typeName", "string" } },
    returnType = "boolean",
    func = function(instance, typeName)
        return typeName == BASE_TYPE_NAME or inheritsFrom(instance.instanceClass, typeName)
    end
})

defineBaseFunction({
    name = "getFullName",
    description = "Returns the names of the ancestors and the instance, joined by dots.",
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

defineBaseFunction({
    name = "render",
    description = "Renders the instance and its descendants as a JsonGui layout, and draws it if the instance has a gui.\n"
        .. "Throws if the instance is destroyed.",
    parameters = { { "force?", "boolean", "Apply every property again, even where the layout did not change. False when left out." } },
    returnType = "table",
    func = function(instance, force)
        ErrorHandler.checkCondition("render", not instance.isDestroyed, 1, "The instance is destroyed.", 3)

        local viewWidth, viewHeight = sm.regui.getViewSize()
        local layout = instance.instanceClass.onRender(instance, viewWidth, viewHeight, true)
        if instance.gui then
            instance.gui:render(layout, force == true)
        end

        return layout
    end
})

defineBaseFunction({
    name = "destroy",
    description = "Destroys the children, removes the parent and closes the gui if there is one.",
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

defineBaseFunction({
    name = "clearAllChildren",
    description = "Destroys every child.",
    func = function(instance)
        for _, child in ipairs(instance:getChildren()) do
            child:destroy()
        end
    end
})

function InstanceClass:defineProperty(name, types, description, displayName)
    ErrorHandler.checkCondition("defineProperty", name:match("^%l") ~= nil, 2,
        "The name '" .. name .. "' must be camelCase, starting with a lowercase letter.", 3)

    local isReserved = INSTANCE_FIELDS[name] or baseProperties[name] ~= nil or baseMembers[name] ~= nil
        or baseMembers[getAccessorName("get", name)] ~= nil or baseMembers[getAccessorName("set", name)] ~= nil
    ErrorHandler.checkCondition("defineProperty", not isReserved, 2, "The name '" .. name .. "' is used by every instance.", 3)

    local ancestor = self.baseClass
    while ancestor do
        ErrorHandler.checkCondition("defineProperty", ancestor.propertyDefinitions[name] == nil, 2,
            "The name '" .. name .. "' is already defined by '" .. ancestor.typename .. "'.", 3)

        ancestor = ancestor.baseClass
    end

    self.propertyDefinitions[name] = {
        types = types,
        description = description,
        displayName = displayName or humanize(name),
        options = nil
    }

    self.instanceMetatable = false

    for _, instanceClass in pairs(InstanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

---Restricts a string property to a fixed list of values; the editor shows it as a drop-down.
function InstanceClass:setPropertyOptions(name, options)
    local definition = self.propertyDefinitions[name]
    ErrorHandler.checkCondition("setPropertyOptions", definition ~= nil, 2,
        "The property '" .. tostring(name) .. "' is not defined by '" .. self.typename .. "'.", 3)
    ErrorHandler.checkCondition("setPropertyOptions", type(options) == "table" and #options > 0, 3,
        "The options must be a non-empty array of strings.", 3)

    definition.options = options
    self.instanceMetatable = false

    for _, instanceClass in pairs(InstanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end


function InstanceClass:defineMethod(name, func, description, returnType)
    ErrorHandler.checkCondition("defineMethod", name:match("^%l") ~= nil, 2,
        "The name '" .. name .. "' must be camelCase, starting with a lowercase letter.", 3)
    ErrorHandler.checkCondition("defineMethod", not (INSTANCE_FIELDS[name] or baseProperties[name] or baseMembers[name]), 2,
        "The name '" .. name .. "' is used by every instance.", 3)

    self.methodDefinitions[name] = { func = func, description = description, returnType = returnType }
    self.instanceMetatable = false

    for _, instanceClass in pairs(InstanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end

local function createInstanceMetatable(instanceClass)
    local typeName = instanceClass.typename
    local typeId = instanceClass:getTypeId()
    local properties = {}
    local members = { __type = typeName }

    for name, property in pairs(baseProperties) do
        properties[name] = property
    end

    for name, member in pairs(baseMembers) do
        members[name] = member
    end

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
        local getterName = getAccessorName("get", name)
        local setterName = getAccessorName("set", name)

        local function getterFunc(instance)
            ErrorHandler.checkEnvironment(getterName, "client", nil, 3)
            ErrorHandler.checkSelf(getterName, instance, typeName, 3)

            return instance.propertyValues[name]
        end

        local function setterFunc(instance, value)
            ErrorHandler.checkEnvironment(setterName, "client", nil, 3)
            ErrorHandler.checkSelf(setterName, instance, typeName, 3)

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

                ErrorHandler.checkCondition(setterName, found, 2,
                    name .. " must be one of: " .. table.concat(options, ", ") .. ".", 3)
            end

            for _, expectedType in ipairs(definition.types) do
                if expectedType ~= "integer" and expectedType == valueType then
                    instance.propertyValues[name] = value
                    instance.changedProperties[name] = true
                    return
                end
            end

            ErrorHandler.checkArgument(setterName, value, 2, definition.types, 3)

            instance.propertyValues[name] = value
            instance.changedProperties[name] = true
        end

        members[getterName] = getterFunc
        members[setterName] = setterFunc
        properties[name] = { get = getterFunc, set = setterFunc }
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
        __typeid = typeId,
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
        self.instanceMetatable = createInstanceMetatable(self)
    end

    local className = self.typename:match("[^%.]+$")
    local nameNumber = (nextNameNumbers[className] or 0) + 1
    nextNameNumbers[className] = nameNumber

    local instance = setmetatable({
        instanceClass = self,
        propertyValues = { name = className .. nameNumber },
        changedProperties = {}, -- The properties that were set once; a render writes them even at their default, so the change shows
        customProperties = {},
        childList = {},
        isDestroyed = false,
        uniqueId = sm.uuid.generateRandom()
    }, self.instanceMetatable)

    self.onCreate(instance)

    return instance
end

function InstanceClass:onCreate() end

function InstanceClass:onInit() end

function InstanceClass:createWidget(typeName)
    return InstanceManager.createInstance(typeName or DEFAULT_TYPE_NAME)
end

MetaGenerator.defineType(InstanceClass, {
    name = "InstanceClass",
    description = "Describes a type of instance: its properties, parent class and hooks.",
    fields = {
        { "super", "InstanceClass|nil", "The class this class inherits from, for calling its hooks. Nil for a root class." }
    },
    functions = {
        {
            name = "getType",
            description = "The type name of the class.",
            returnType = "string"
        },
        {
            name = "getTypeId",
            description = "The numeric type id of the class.",
            returnType = "number"
        },
        {
            name = "getBaseClass",
            description = "The class this class inherits from, or nil for a root class.",
            returnType = "InstanceClass|nil"
        },
        {
            name = "getDescription",
            description = "The description of the class.",
            returnType = "string"
        },
        {
            name = "setDescription",
            description = "Sets the description of the class.",
            parameters = { { "description", "string" } }
        },
        {
            name = "getDisplayName",
            description = "The name the editor shows for the class. Defaults to the class name in words, like `Gui Object` for `ReGui.GuiObject`.",
            returnType = "string"
        },
        {
            name = "setDisplayName",
            description = "Sets the name the editor shows for the class.",
            parameters = { { "displayName", "string" } }
        },
        {
            name = "isParentable",
            description = "Whether instances of this class can be given a parent. A derived class inherits it from its base class.",
            returnType = "boolean"
        },
        {
            name = "setParentable",
            description = "Sets whether instances of this class can be given a parent.",
            parameters = { { "parentable", "boolean" } }
        },
        {
            name = "isCreatable",
            description = "Whether the user can create instances of this class. Defaults to true and is not inherited, so a base class can be abstract.",
            returnType = "boolean"
        },
        {
            name = "setCreatable",
            description = "A class that is not creatable has no `createX` shorthand, and `create` and `createWidget` throw for it.",
            parameters = { { "creatable", "boolean" } }
        },
        {
            name = "areCustomPropertiesAllowed",
            description = "Whether instances of this class can have custom properties. A derived class inherits it from its base class. Defaults to true.",
            returnType = "boolean"
        },
        {
            name = "setCustomPropertiesAllowed",
            description = "Sets whether instances of this class can have custom properties, see `setCustomProperty`.",
            parameters = { { "allowed", "boolean" } }
        },
        {
            name = "onRender",
            static = true,
            description = "Renders an instance as a layout. `self` is the instance.\n"
                .. "A derived class defines its own, and calls its base class's first: `BaseClass.onRender(self, parentWidth, parentHeight, isRoot)`.",
            parameters = {
                { "self", BASE_TYPE_NAME },
                { "parentWidth", "number" },
                { "parentHeight", "number" },
                { "isRoot", "boolean" }
            },
            returnType = "table"
        },
        {
            name = "onCreate",
            static = true,
            description = "Called with the new instance by `createInstance`. `self` is the instance.\n"
                .. "A derived class defines its own to set defaults, and calls its base class's first: `BaseClass.onCreate(self)`.",
            parameters = { { "self", BASE_TYPE_NAME } }
        },
        {
            name = "onInit",
            description = "Called once for the class, before an instance of it is created or the meta file is generated. `self` is the class.\n"
                .. "A derived class defines its own to define its properties and set its flags. Its ancestors run first."
        },
        {
            name = "defineProperty",
            description = "Adds a property with a getter and a setter. Throws if the name is used by every instance,\n"
                .. "or if an ancestor class already defines a property with this name.",
            parameters = {
                { "name", "string" },
                { "types", "string[]", "The type names a value may have." },
                { "description", "string" },
                { "displayName?", "string", "The name the editor shows. Defaults to the name in words, like `Anchor Point` for `anchorPoint`." }
            }
        },
        {
            name = "defineField",
            description = "Documents a raw field that the class stores on its instances, in the meta file.",
            parameters = {
                { "name", "string" },
                { "typeName", "string" },
                { "description", "string" }
            }
        },
        {
            name = "defineMethod",
            description = "Adds a function that every instance of the class has. Its first argument is the instance.",
            parameters = {
                { "name", "string" },
                { "func", "function" },
                { "description?", "string" },
                { "returnType?", "string", "The EmmyLua type the function returns." }
            }
        },
        {
            name = "createInstance",
            description = "Creates an instance, without a parent, and calls `onCreate` on it.",
            returnType = BASE_TYPE_NAME
        },
        {
            name = "createWidget",
            description = "Creates an instance of any instance class, without a parent. Throws if the class is unknown or cannot be created.",
            parameters = { { "typeName?", "string", "Defaults to `" .. DEFAULT_TYPE_NAME .. "`." } },
            returnType = BASE_TYPE_NAME
        },
        {
            name = "generateMeta",
            description = "Returns the text of an EmmyLua meta file for this class.",
            returnType = "string"
        }
    }
})

InstanceManager = InstanceManager or {
    idCounter = 50000,
    instanceClasses = {},
}

---@param name string
---@param description? string
---@param baseTypeName? string The type name of the class to inherit from
---@return InstanceClass
function InstanceManager.defineInstanceClass(name, description, baseTypeName)
    local namespace, className = name:match("^(.-)%.([^%.]+)$")
    ErrorHandler.checkCondition("defineInstanceClass", namespace ~= nil, 1, "Invalid namespace name. Must be in the format 'Namespace.ClassName'.", 3)
    ErrorHandler.checkCondition("defineInstanceClass", className ~= nil, 1, "Invalid class name. Must be in the format 'Namespace.ClassName'.", 3)

    if REGUI_CONFIGURATION_INITIALIZED and not REGUI_CONFIGURATION_DEBUG then
        ErrorHandler.checkCondition("defineInstanceClass", namespace ~= "ReGui", 1, "Invalid namespace name. Cannot use a reserved namespace name.", 3)
    end

    local baseClass
    if baseTypeName ~= nil then
        baseClass = InstanceManager.instanceClasses[baseTypeName]
        ErrorHandler.checkCondition("defineInstanceClass", baseClass ~= nil, 3, "Unknown instance class '" .. baseTypeName .. "'.", 3)
    end

    local typeid = InstanceManager.idCounter
    InstanceManager.idCounter = InstanceManager.idCounter + 1

    local self = newInstanceClass(typeid, name, baseClass)
    self.description = description or ""
    InstanceManager.instanceClasses[name] = self

    print("Defined instance class: " .. name .. " (typeid: " .. typeid .. ")")
    return self
end

function InstanceManager.createInstance(typeName, level)
    level = level or 3

    ErrorHandler.checkArgument("createInstance", typeName, 1, "string", level)

    local instanceClass = InstanceManager.instanceClasses[typeName]
    ErrorHandler.checkCondition("createInstance", instanceClass ~= nil, 1, "Unknown instance class '" .. typeName .. "'.", level)
    ErrorHandler.checkCondition("createInstance", instanceClass.creatable, 1,
        "Instances of '" .. typeName .. "' cannot be created.", level)

    return instanceClass:createInstance()
end

-- META --

getSortedNames = function(tbl)
    local names = {}
    for name, _ in pairs(tbl) do
        names[#names + 1] = name
    end

    table.sort(names)
    return names
end

---Returns the meta text of the instances and of every instance class. `MetaGenerator.generate` adds the namespace around it.
---@return string
function InstanceManager.generateMeta()
    for _, instanceClass in pairs(InstanceManager.instanceClasses) do
        initializeClass(instanceClass)
    end

    local baseVariable = BASE_TYPE_NAME:gsub("%.", "_")

    local baseSection = {}
    appendDescription(baseSection, "Base type of every instance. Instances form a tree through `parent`.")
    table.insert(baseSection, "---@class " .. BASE_TYPE_NAME)

    local basePropertyNames = getSortedNames(baseProperties)
    for _, name in ipairs(basePropertyNames) do
        local property = baseProperties[name]
        table.insert(baseSection, "---@field " .. name .. " " .. table.concat(property.types, "|") .. " " .. property.description)
    end

    for _, field in ipairs(INSTANCE_FIELD_META) do
        table.insert(baseSection, "---@field " .. field[1] .. " " .. field[2] .. " " .. field[3])
    end

    table.insert(baseSection, "local " .. baseVariable .. " = {}")

    local baseFunctions = {}
    for _, name in ipairs(basePropertyNames) do
        local types = table.concat(baseProperties[name].types, "|")

        MetaGenerator.appendFunction(baseFunctions, baseVariable, { name = getAccessorName("get", name), returnType = types })
        MetaGenerator.appendFunction(baseFunctions, baseVariable, {
            name = getAccessorName("set", name),
            description = baseProperties[name].setterDescription,
            parameters = { { "value", types } }
        })
    end

    for _, name in ipairs(getSortedNames(baseFunctionDefinitions)) do
        MetaGenerator.appendFunction(baseFunctions, baseVariable, baseFunctionDefinitions[name])
    end

    local instanceShorthands = {}
    local classShorthands = {}
    local typeNames = getSortedNames(InstanceManager.instanceClasses)
    for _, typeName in ipairs(typeNames) do
        local className = typeName:match("^ReGui%.(%u[%w_]*)$")
        local instanceClass = InstanceManager.instanceClasses[typeName]

        if className and instanceClass.creatable then
            local shorthand = { name = "create" .. className, returnType = typeName }

            MetaGenerator.appendFunction(classShorthands, "InstanceClassShorthands", shorthand)

            if instanceClass.parentable then
                MetaGenerator.appendFunction(instanceShorthands, "InstanceShorthands", shorthand)
            end
        end
    end

    local blocks = {
        table.concat(baseSection, "\n") .. "\n\n" .. table.concat(baseFunctions, "\n")
    }

    if #instanceShorthands > 0 then
        blocks[#blocks + 1] = "---@class " .. BASE_TYPE_NAME .. "\nlocal InstanceShorthands = {}\n\n" .. table.concat(instanceShorthands, "\n")
    end

    if #classShorthands > 0 then
        blocks[#blocks + 1] = "---@class InstanceClass\nlocal InstanceClassShorthands = {}\n\n" .. table.concat(classShorthands, "\n")
    end

    for _, typeName in ipairs(typeNames) do
        blocks[#blocks + 1] = InstanceManager.instanceClasses[typeName]:generateMeta()
    end

    return table.concat(blocks, "\n\n")
end

-- PUBLIC API --

sm.regui.instances = {}

function sm.regui.instances.defineClass(name, description, baseTypeName)
    return InstanceManager.defineInstanceClass(name, description, baseTypeName)
end

function sm.regui.instances.create(typeName)
    if typeName == nil then
        typeName = DEFAULT_TYPE_NAME
    end

    return InstanceManager.createInstance(typeName)
end

function sm.regui.instances.getClass(typeName)
    local instanceClass = InstanceManager.instanceClasses[typeName]
    ErrorHandler.checkCondition("getClass", instanceClass ~= nil, 1, "Unknown instance class '" .. typeName .. "'.", 3)

    return instanceClass
end

function sm.regui.instances.getClasses()
    local classes = {}
    for typeName, instanceClass in pairs(InstanceManager.instanceClasses) do
        classes[typeName] = instanceClass
    end

    -- A class sets its flags, like `creatable`, in `onInit`, so the caller must see them after it ran.
    for _, instanceClass in pairs(classes) do
        initializeClass(instanceClass)
    end

    return classes
end

sm.regui.instances.defineInstanceClass = sm.regui.instances.defineClass
sm.regui.instances.generateMeta = MetaGenerator.generate

MetaGenerator.defineType(sm.regui.instances, {
    name = "ReGui.Instances",
    variable = "instances",
    namespace = true,
    description = "Defines instance classes and creates instances of them.",
    fieldDescription = "Defines, creates and renders instance classes.",
    functions = {
        {
            name = "defineClass",
            description = "Defines a new instance class.\n"
                .. "Once ReGui is loaded, the namespace `ReGui` is reserved, unless `REGUI_CONFIGURATION_DEBUG` is set.\n"
                .. "Throws if `name` is not in the format `Namespace.ClassName` or if `baseTypeName` names an unknown class.",
            parameters = {
                { "name", "string", "The type name, in the format `Namespace.ClassName`." },
                { "description?", "string" },
                { "baseTypeName?", "string", "The type name of the class to inherit from." }
            },
            returnType = "InstanceClass"
        },
        {
            name = "create",
            description = "Creates an instance, without a parent. Throws if the class is unknown or cannot be created.",
            parameters = { { "typeName?", "string", "Defaults to `" .. DEFAULT_TYPE_NAME .. "`." } },
            returnType = "ReGui.Instance"
        },
        {
            name = "getClass",
            description = "Returns an instance class. Throws if the class is unknown.",
            parameters = { { "typeName", "string" } },
            returnType = "InstanceClass"
        },
        {
            name = "getClasses",
            description = "Returns a copy of the table of all instance classes, by type name.",
            returnType = "table<string, InstanceClass>"
        },
        {
            name = "generateMeta",
            description = "Returns the text of the EmmyLua meta file of the whole library, which is `ReGui.d.lua`.",
            returnType = "string"
        },
        {
            name = "defineInstanceClass",
            deprecated = "Use defineClass instead.",
            parameters = {
                { "name", "string", "The type name, in the format `Namespace.ClassName`." },
                { "description?", "string" },
                { "baseTypeName?", "string", "The type name of the class to inherit from." }
            },
            returnType = "InstanceClass"
        }
    }
})
