local BASE_TYPE_NAME = InstanceManager.BASE_TYPE_NAME
local DEFAULT_TYPE_NAME = InstanceManager.DEFAULT_TYPE_NAME
local inheritsFrom = InstanceManager.inheritsFrom
local defineBaseFunction = InstanceManager.defineBaseFunction
local findChild = InstanceManager.findChild
local addDescendants = InstanceManager.addDescendants
local isDescendant = InstanceManager.isDescendant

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
