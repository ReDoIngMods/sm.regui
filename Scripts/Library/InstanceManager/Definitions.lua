local InstanceClass = InstanceManager.InstanceClass
local getAccessorName = InstanceManager.getAccessorName
local humanize = InstanceManager.humanize
local inheritsFrom = InstanceManager.inheritsFrom
local INSTANCE_FIELDS = InstanceManager.INSTANCE_FIELDS
local baseProperties = InstanceManager.baseProperties
local baseMembers = InstanceManager.baseMembers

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

    self.methodDefinitions[name] = {
        func = func,
        description = description,
        returnType = returnType
    }
    self.instanceMetatable = false

    for _, instanceClass in pairs(InstanceManager.instanceClasses) do
        if inheritsFrom(instanceClass, self.typename) then
            instanceClass.instanceMetatable = false
        end
    end
end
