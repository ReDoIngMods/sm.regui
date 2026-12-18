---The EmmyLua meta text of instance classes, of the instances and of the whole library (`ReGui.d.lua`).
local InstanceClass = InstanceManager.InstanceClass
local initializeClass = InstanceManager.initializeClass
local getAccessorName = InstanceManager.getAccessorName
local baseProperties = InstanceManager.baseProperties
local baseFunctionDefinitions = InstanceManager.baseFunctionDefinitions
local INSTANCE_FIELD_META = InstanceManager.INSTANCE_FIELD_META
local BASE_TYPE_NAME = InstanceManager.BASE_TYPE_NAME
local DEFAULT_TYPE_NAME = InstanceManager.DEFAULT_TYPE_NAME

local appendDescription = MetaGenerator.appendDescription

local function getSortedNames(tbl)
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
            name = "areChildrenAllowed",
            description = "Whether instances of this class can have children. A derived class inherits it from its base class. Defaults to true.",
            returnType = "boolean"
        },
        {
            name = "setChildrenAllowed",
            description = "Sets whether instances of this class can have children, such as a UI component that has none.",
            parameters = { { "allowed", "boolean" } }
        },
        {
            name = "setPropertyOptions",
            description = "Limits a string property to a list of values: the editor shows a drop-down, and setting any other value throws.",
            parameters = { { "name", "string" }, { "options", "string[]" } }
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
