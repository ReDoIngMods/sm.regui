InstanceManager = InstanceManager or {
    idCounter = 50000,
    instanceClasses = {},
}

local DEFAULT_NAMESPACE = "ReGui"
local DEFAULT_TYPE_NAME = DEFAULT_NAMESPACE .. ".Frame"
local BASE_TYPE_NAME = "ReGui.Instance"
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

function InstanceClass:defineField(name, typeName, description)
    table.insert(self.fieldDefinitions, {
        name = name,
        typeName = typeName,
        description = description
    })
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

InstanceManager.InstanceClass = InstanceClass
InstanceManager.initializeClass = initializeClass
InstanceManager.getAccessorName = getAccessorName
InstanceManager.inheritsFrom = inheritsFrom
InstanceManager.humanize = humanize
InstanceManager.getCreateShorthand = getCreateShorthand
InstanceManager.BASE_TYPE_NAME = BASE_TYPE_NAME
InstanceManager.DEFAULT_TYPE_NAME = DEFAULT_TYPE_NAME

dofile("$CONTENT_DATA/Scripts/Library/InstanceManager/Members.lua")
dofile("$CONTENT_DATA/Scripts/Library/InstanceManager/Functions.lua")
dofile("$CONTENT_DATA/Scripts/Library/InstanceManager/Definitions.lua")
dofile("$CONTENT_DATA/Scripts/Library/InstanceManager/Metatable.lua")

local nextNameNumbers = {}

function InstanceClass:createInstance()
    initializeClass(self)

    if not self.instanceMetatable then
        self.instanceMetatable = InstanceManager.createInstanceMetatable(self)
    end

    local className = self.typename:match("[^%.]+$")
    local nameNumber = (nextNameNumbers[className] or 0) + 1
    nextNameNumbers[className] = nameNumber

    local instance = setmetatable({
        instanceClass = self,
        propertyValues = { name = className .. nameNumber },
        -- The properties that were set once; a render writes them even at their default, so the change shows.
        changedProperties = {},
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
    copyTableData(InstanceManager.instanceClasses, classes)

    -- A class sets its flags, like `creatable`, in `onInit`, so the caller must see them after it ran.
    for _, instanceClass in pairs(classes) do
        initializeClass(instanceClass)
    end

    return classes
end

sm.regui.instances.defineInstanceClass = sm.regui.instances.defineClass
sm.regui.instances.generateMeta = MetaGenerator.generate

dofile("$CONTENT_DATA/Scripts/Library/InstanceMeta.lua")
