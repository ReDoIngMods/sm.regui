local BASE_TYPE_NAME = InstanceManager.BASE_TYPE_NAME
local getAccessorName = InstanceManager.getAccessorName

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

InstanceManager.INSTANCE_FIELDS = INSTANCE_FIELDS
InstanceManager.INSTANCE_FIELD_META = INSTANCE_FIELD_META
InstanceManager.baseProperties = baseProperties
InstanceManager.baseMembers = baseMembers
InstanceManager.baseFunctionDefinitions = baseFunctionDefinitions
InstanceManager.defineBaseFunction = defineBaseFunction
InstanceManager.findChild = findChild
InstanceManager.addDescendants = addDescendants
InstanceManager.isDescendant = isDescendant
