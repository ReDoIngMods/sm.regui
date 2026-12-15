local internal = InstanceManager.internal

local InstanceClass = internal.InstanceClass
local getAccessorName = internal.getAccessorName
local getCreateShorthand = internal.getCreateShorthand
local baseProperties = internal.baseProperties
local baseMembers = internal.baseMembers

function internal.createInstanceMetatable(instanceClass)
    local typeName = instanceClass.typename
    local typeId = instanceClass:getTypeId()
    local properties = {}
    local members = { __type = typeName }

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
