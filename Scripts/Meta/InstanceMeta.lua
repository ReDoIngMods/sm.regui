--- The EmmyLua meta text of instance classes, of the instances and of the whole library (`ReGui.d.lua`).

local function getSortedNames(tbl)
    local names = {}
    for name, _ in pairs(tbl) do
        names[#names + 1] = name
    end

    table.sort(names)
    return names
end

--- Returns a `---@field` line, with the description of the member when there is one.
local function getFieldLine(typeName, name, types)
    local description = sm.regui.docs.get(typeName, name)

    return "---@field " .. name .. " " .. types .. (description and " " .. description or "")
end

--- Base type of every instance. Instances form a tree through `parent`.
---@owner ReGui.Instance

--- Returns the meta text of the instances and of every instance class. `sm.regui.metaGenerator.generateMeta` adds the namespace around it.
---@return string
function sm.regui.instanceManager.generateMeta()
    for _, instanceClass in pairs(sm.regui.instanceManager.instanceClasses) do
        sm.regui.instanceManager.initializeClass(instanceClass)
    end

    local baseVariable = "ReGui_Instance"

    local baseSection = {}
    sm.regui.metaGenerator.appendDescription(baseSection, sm.regui.docs.get("ReGui.Instance"))

    table.insert(baseSection, "---@class ReGui.Instance")

    local basePropertyNames = getSortedNames(sm.regui.instanceManager.baseProperties)
    for _, name in ipairs(basePropertyNames) do
        local property = sm.regui.instanceManager.baseProperties[name]
        table.insert(baseSection, getFieldLine("ReGui.Instance", name, table.concat(property.types, "|")))
    end

    for _, field in ipairs(sm.regui.instanceManager.instanceFieldMeta) do
        table.insert(baseSection, getFieldLine("ReGui.Instance", field[1], field[2]))
    end

    table.insert(baseSection, "local " .. baseVariable .. " = {}")

    local baseFunctions = {}
    for _, name in ipairs(basePropertyNames) do
        local types = table.concat(sm.regui.instanceManager.baseProperties[name].types, "|")

        sm.regui.metaGenerator.appendFunction(baseFunctions, baseVariable, {
            name = sm.regui.instanceManager.getAccessorName("get", name),
            returnType = types
        })

        local setterName = sm.regui.instanceManager.getAccessorName("set", name)

        -- A setter is described only where it does more than the property says, like `setParent`.
        sm.regui.metaGenerator.appendFunction(baseFunctions, baseVariable, {
            name = setterName,
            parameters = {
                { "value", types }
            }
        }, sm.regui.metaGenerator.hasDescription("ReGui.Instance", setterName) and "ReGui.Instance" or nil)
    end

    for _, name in ipairs(getSortedNames(sm.regui.instanceManager.baseFunctionDefinitions)) do
        sm.regui.metaGenerator.appendFunction(baseFunctions, baseVariable, sm.regui.instanceManager.baseFunctionDefinitions[name], "ReGui.Instance")
    end

    local instanceShorthands = {}
    local classShorthands = {}
    local typeNames = getSortedNames(sm.regui.instanceManager.instanceClasses)
    for _, typeName in ipairs(typeNames) do
        local className = typeName:match("^ReGui%.(%u[%w_]*)$")
        local instanceClass = sm.regui.instanceManager.instanceClasses[typeName]

        if className and instanceClass.creatable then
            local shorthand = {
                name = "create" .. className,
                returnType = typeName
            }

            sm.regui.metaGenerator.appendFunction(classShorthands, "InstanceClassShorthands", shorthand)

            if instanceClass.parentable then
                sm.regui.metaGenerator.appendFunction(instanceShorthands, "InstanceShorthands", shorthand)
            end
        end
    end

    local blocks = {
        table.concat(baseSection, "\n") .. "\n\n" .. table.concat(baseFunctions, "\n")
    }

    if #instanceShorthands > 0 then
        blocks[#blocks + 1] = "---@class ReGui.Instance\nlocal InstanceShorthands = {}\n\n" .. table.concat(instanceShorthands, "\n")
    end

    if #classShorthands > 0 then
        blocks[#blocks + 1] = "---@class InstanceClass\nlocal InstanceClassShorthands = {}\n\n" .. table.concat(classShorthands, "\n")
    end

    for _, typeName in ipairs(typeNames) do
        blocks[#blocks + 1] = sm.regui.instanceManager.instanceClasses[typeName]:generateMeta()
    end

    return table.concat(blocks, "\n\n")
end

function sm.regui.instanceManager.InstanceClass:generateMeta()
    sm.regui.instanceManager.initializeClass(self)

    local lines = {}
    sm.regui.metaGenerator.appendDescription(lines, sm.regui.docs.get(self.typename))

    if not self.creatable then
        table.insert(lines, "---Not creatable.")
    end

    local classLine = "---@class " .. self.typename
    if self.typename ~= "ReGui.Instance" then
        local baseTypeName = self.baseClass and self.baseClass.typename or "ReGui.Instance"
        classLine = classLine .. " : " .. baseTypeName
    end

    table.insert(lines, classLine)

    local propertyNames = getSortedNames(self.propertyDefinitions)
    for _, name in ipairs(propertyNames) do
        local definition = self.propertyDefinitions[name]
        local types = sm.regui.metaGenerator.formatTypes(definition.types)

        table.insert(lines, getFieldLine(self.typename, name, types))
    end

    for _, field in ipairs(self.fieldDefinitions) do
        table.insert(lines, getFieldLine(self.typename, field.name, field.typeName))
    end

    local variableName = self.typename:gsub("%.", "_")
    table.insert(lines, "local " .. variableName .. " = {}")

    local function appendFunction(returnType, name, parameters)
        sm.regui.metaGenerator.appendFunction(lines, variableName, {
            name = name,
            parameters = parameters,
            returnType = returnType
        })
    end

    for _, name in ipairs(propertyNames) do
        local types = sm.regui.metaGenerator.formatTypes(self.propertyDefinitions[name].types)

        appendFunction(types, sm.regui.instanceManager.getAccessorName("get", name), {})
        appendFunction(nil, sm.regui.instanceManager.getAccessorName("set", name), { { "value", types } })
    end

    for _, name in ipairs(getSortedNames(self.methodDefinitions)) do
        local definition = self.methodDefinitions[name]

        sm.regui.metaGenerator.appendFunction(lines, variableName, {
            name = name,
            parameters = definition.parameters,
            returnType = definition.returnType
        }, self.typename)
    end

    return table.concat(lines, "\n")
end

--- Describes a type of instance: its properties, parent class and hooks.
sm.regui.metaGenerator.defineType(sm.regui.instanceManager.InstanceClass, {
    name = "InstanceClass",
    fields = {
        --- The class this class inherits from, for calling its hooks. Nil for a root class.
        { "super", "InstanceClass|nil" },
        --- The layout values that every instance of the class starts with, like `NeedMouse`. Only the table of the class itself is used, not the one of its base class.
        { "layoutDefaults", "table|nil" },
        --- The type name of the class, like `ReGui.Label`.
        { "typename", "string" },
        --- The class this class inherits from. Nil for a root class. Read it with `getBaseClass`.
        { "baseClass", "InstanceClass|nil" },
        --- The properties that the class defines itself, not the ones of its base classes, by name.
        { "propertyDefinitions", "table<string, table>" },
        --- The id of the mod that defined the class.
        { "modId", "string" },
        --- Whether the user can create instances of the class. Read it with `isCreatable`.
        { "creatable", "boolean" },
        --- Whether instances of the class can be given a parent. Read it with `isParentable`.
        { "parentable", "boolean" },
        --- Whether instances of the class can have children. Read it with `areChildrenAllowed`.
        { "childrenAllowed", "boolean" },
        --- Whether instances of the class can have custom properties. Read it with `areCustomPropertiesAllowed`.
        { "customPropertiesAllowed", "boolean" },
        --- The JsonGui widget type that the class renders as, like `TextBox`. A class without one renders as a `Widget`.
        { "widgetType", "string|nil" },
        --- Whether the class is a UI component: a widget without a picture of its own, which changes how its parent lays out or sizes widgets.
        { "isComponent", "boolean|nil" },
        --- Components of the same kind cannot share a parent.
        { "uniqueKind", "string|nil" },
        --- Set by a component that places the children of its parent. A parent has one such component.
        { "layoutKind", "boolean|nil" },
        --- The order in which the components of a widget resolve its size, lowest first.
        { "resolveOrder", "number|nil" },
        --- Checks whether an instance of the class may get this parent. Returns false and the reason if not.
        { "canBeChildOf", "fun(instance: ReGui.Instance, parent: ReGui.Instance): boolean, string|nil" },
        --- Changes the size of the widget that the component belongs to, after its own size has been resolved. `self` is the component.
        { "onResolveSize", "fun(self: ReGui.Instance, width: number, height: number): number, number" },
        --- The space the widget keeps clear around itself. `self` is the component.
        { "onGetMargin", "fun(self: ReGui.Instance, containerWidth: number, containerHeight: number): number, number, number, number" },
        --- The space the widget keeps clear inside itself, around its children. `self` is the component.
        { "onGetPadding", "fun(self: ReGui.Instance, width: number, height: number): number, number, number, number" },
        --- Positions the drawn children of the widget, by filling `placements[child]`. `self` is the component.
        { "onPlaceChildren", "fun(self: ReGui.Instance, items: ReGui.Instance[], originX: number, originY: number, width: number, height: number, placements: table<ReGui.Instance, table>)" }
    },
    functions = {
        --- The type name of the class.
        {
            name = "getType",
            returnType = "string"
        },
        --- The numeric type id of the class.
        {
            name = "getTypeId",
            returnType = "number"
        },
        --- The class this class inherits from, or nil for a root class.
        {
            name = "getBaseClass",
            returnType = "InstanceClass|nil"
        },
        --- The name the editor shows for the class. Defaults to the class name in words, like `Gui Object` for `ReGui.GuiObject`.
        {
            name = "getDisplayName",
            returnType = "string"
        },
        --- Sets the name the editor shows for the class.
        {
            name = "setDisplayName",
            parameters = { { "displayName", "string" } }
        },
        --- The category the editor lists the class under, or nil before the widget set that has the class gave it one. Derived classes do not inherit it.
        {
            name = "getCategory",
            returnType = "string|nil"
        },
        --- Sets the category the editor lists the class under. A class that does not set one is listed under the name of the widget set that has its script. In the Toolbox an addon's category shows as `<addon name> - <category>`.
        {
            name = "setCategory",
            parameters = { { "category", "string" } }
        },
        --- Whether instances of this class can be given a parent. A derived class inherits it from its base class.
        {
            name = "isParentable",
            returnType = "boolean"
        },
        --- Sets whether instances of this class can be given a parent.
        {
            name = "setParentable",
            parameters = { { "parentable", "boolean" } }
        },
        --- Whether the user can create instances of this class. Defaults to true and is not inherited, so a base class can be abstract.
        {
            name = "isCreatable",
            returnType = "boolean"
        },
        --- A class that is not creatable has no `createX` shorthand, and `create` and `createWidget` throw for it.
        {
            name = "setCreatable",
            parameters = { { "creatable", "boolean" } }
        },
        --- Whether instances of this class can have children. A derived class inherits it from its base class. Defaults to true.
        {
            name = "areChildrenAllowed",
            returnType = "boolean"
        },
        --- Sets whether instances of this class can have children, such as a UI component that has none.
        {
            name = "setChildrenAllowed",
            parameters = { { "allowed", "boolean" } }
        },
        --- Limits a string property to a list of values: the editor shows a drop-down, and setting any other value throws.
        {
            name = "setPropertyOptions",
            parameters = { { "name", "string" }, { "options", "string[]" } }
        },
        --- Lets the editor pick the value of a string property from files: a button next to the text field, and a drop target. `kind` says what is picked; the editor knows "video" (a `.revideo` folder, or a video file that it converts first).
        {
            name = "setPropertyPicker",
            parameters = { { "name", "string" }, { "kind", "string" } }
        },
        --- Gives a number property a range: the editor shows a slider next to the number field. A value outside the range can still be typed and set.
        --- The maximum can be the name of another number property of the class: the slider then goes up to that property's value on each widget.
        {
            name = "setPropertyRange",
            parameters = { { "name", "string" }, { "minimum", "number" }, { "maximum", "number|string" } }
        },
        --- Whether instances of this class can have custom properties. A derived class inherits it from its base class. Defaults to true.
        {
            name = "areCustomPropertiesAllowed",
            returnType = "boolean"
        },
        --- Sets whether instances of this class can have custom properties, see `setCustomProperty`.
        {
            name = "setCustomPropertiesAllowed",
            parameters = { { "allowed", "boolean" } }
        },
        --- Renders an instance as a layout. `self` is the instance.
        --- A derived class defines its own, and calls its base class's first: `BaseClass.onRender(self, parentWidth, parentHeight, isRoot)`.
        {
            name = "onRender",
            static = true,
            parameters = {
                { "self", "ReGui.Instance" },
                { "parentWidth", "number" },
                { "parentHeight", "number" },
                { "isRoot", "boolean" }
            },
            returnType = "table"
        },
        --- Called with the new instance by `createInstance`. `self` is the instance.
        --- A derived class defines its own to set defaults, and calls its base class's first: `BaseClass.onCreate(self)`.
        {
            name = "onCreate",
            static = true,
            parameters = { { "self", "ReGui.Instance" } }
        },
        --- Called once for the class, before an instance of it is created or the meta file is generated. `self` is the class.
        --- A derived class defines its own to define its properties and set its flags. Its ancestors run first.
        {
            name = "onInit"
        },
        --- Adds a property with a getter and a setter. Throws if the name is used by every instance,
        --- or if an ancestor class already defines a property with this name.
        ---@arg displayName The name the editor shows. Defaults to the name in words, like `Anchor Point` for `anchorPoint`.
        ---@arg types The type names a value may have.
        {
            name = "defineProperty",
            parameters = {
                { "name", "string" },
                { "types", "string[]" },
                { "displayName?", "string" }
            }
        },
        --- Documents a raw field that the class stores on its instances, in the meta file.
        {
            name = "defineField",
            parameters = {
                { "name", "string" },
                { "typeName", "string" }
            }
        },
        --- Adds a function that every instance of the class has. Its first argument is the instance.
        ---@arg returnType The EmmyLua type the function returns.
        ---@arg parameters The parameters after the instance, as `{ name, type }` pairs, for the meta file: `{ { "seconds", "number" } }`. A name ending in `?` is optional.
        {
            name = "defineMethod",
            parameters = {
                { "name", "string" },
                { "func", "function" },
                { "returnType?", "string" },
                { "parameters?", "string[][]" }
            }
        },
        --- Creates an instance, without a parent, and calls `onCreate` on it.
        {
            name = "createInstance",
            returnType = "ReGui.Instance"
        },
        --- Creates an instance of any instance class, without a parent. Throws if the class is unknown or cannot be created.
        ---@arg typeName Defaults to `ReGui.Frame`.
        {
            name = "createWidget",
            parameters = {
                { "typeName?", "string" }
            },
            returnType = "ReGui.Instance"
        },
        --- Returns the text of an EmmyLua meta file for this class.
        {
            name = "generateMeta",
            returnType = "string"
        }
    }
})

--- Defines, creates and renders instance classes.
---@owner ReGui
---@member instances

--- Defines instance classes and creates instances of them.
sm.regui.metaGenerator.defineType(sm.regui.instances, {
    name = "ReGui.Instances",
    variable = "instances",
    namespace = true,
    functions = {
        --- Defines a new instance class.
        --- Once ReGui is loaded, the namespace `ReGui` is reserved, unless `REGUI_CONFIGURATION_DEBUG` is set.
        --- Throws if `name` is not in the format `Namespace.ClassName` or if `baseTypeName` names an unknown class.
        ---@arg baseTypeName The type name of the class to inherit from.
        ---@arg name The type name, in the format `Namespace.ClassName`.
        {
            name = "defineInstanceClass",
            parameters = {
                { "name", "string" },
                { "baseTypeName?", "string" }
            },
            returnType = "InstanceClass"
        },
        --- Creates an instance, without a parent. Throws if the class is unknown or cannot be created.
        ---@arg typeName Defaults to `ReGui.Frame`.
        {
            name = "createInstance",
            parameters = {
                { "typeName?", "string" }
            },
            returnType = "ReGui.Instance"
        },
        --- Returns an instance class. Throws if the class is unknown.
        {
            name = "getInstanceClass",
            parameters = {
                { "typeName", "string" }
            },
            returnType = "InstanceClass"
        },
        --- Returns a copy of the table of all instance classes, by type name.
        {
            name = "getInstanceClasses",
            returnType = "table<string, InstanceClass>"
        }
    }
})

--- Reads the descriptions of the library from language files.
---@owner ReGui
---@member docs

--- Descriptions of the types, functions and properties of ReGui, which live in language files instead of in the code.
sm.regui.metaGenerator.defineType(sm.regui.docs, {
    name = "ReGui.Docs",
    variable = "docs",
    namespace = true,
    functions = {
        --- Adds a JSON file of descriptions, like the generated `ReGui/Language/English/Descriptions.json`: `{ "MyAddon.MyWidget": { "description": "...", "members": { "memberName": "..." } } }`. Make it with `generate`. Read when the meta file or the editor needs descriptions.
        ---@arg path The path of the file, like `$CONTENT_DATA/ReGui/Language/English/MyAddon.json`.
        {
            name = "addFile",
            parameters = { { "path", "string" } }
        },
        --- Returns the description of a type, of one of its members, or of a parameter of a member; nil, with a warning in the log, when no file has it.
        ---@arg member The property, field or function. Without it the description of the type is returned.
        ---@arg owner The type name, like `ReGui.Frame`.
        ---@arg parameter The parameter of the member.
        {
            name = "get",
            parameters = { { "owner", "string" }, { "member?", "string" }, { "parameter?", "string" } },
            returnType = "string|nil"
        },
        --- Writes the descriptions that the doc comments in Lua files hold to a JSON file, for `addFile`. Only works in the editor.
        --- A comment above a definition describes it: `---Text` above `defineInstanceClass`, `defineProperty`, `defineType` and the entries of its lists, with `---@arg name Text` for a parameter.
        --- A class can list its properties in one block above `onInit`: `---@property name Text`.
        --- Where no definition follows, `---@owner Type` and `---@member name` say what a comment describes.
        ---@arg sources The paths of the Lua files to read. Defaults to the files of ReGui.
        ---@arg output The path of the JSON file to write. Defaults to the file of ReGui.
        {
            name = "generate",
            parameters = { { "sources?", "string[]" }, { "output?", "string" } }
        }
    }
})

--- Loads what the running mod lists in `ReGui/Widgets/Database/widgets.widgetdb`: its types and widget classes, and the descriptions in `ReGui/Language/English/Descriptions.json`. Call it once from the scripts of an addon, after ReGui is loaded.
--- The ReGui Editor does it by itself for every addon. A mod without a database loads nothing, and a second call does nothing.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "loadWidgetDatabase"
})

--- Reads the widget databases of mods.
---@owner ReGui
---@member widgetDatabase

--- The widget databases of mods: `ReGui/Widgets/Database/widgets.widgetdb` lists widget sets, and each set lists the scripts of its types and widget classes.
sm.regui.metaGenerator.defineType(sm.regui.widgetDatabase, {
    name = "ReGui.WidgetDatabase",
    variable = "widgetDatabase",
    namespace = true,
    functions = {
        --- Lists every Lua file a mod has in its database, types first, with the file of its descriptions. Use it to make the descriptions with `docs.generate`.
        ---@arg content The mod, like `$CONTENT_<id of the mod>`.
        {
            name = "getSourceFiles",
            parameters = { { "content", "string" } },
            returnType = "string[], string|nil"
        }
    }
})
