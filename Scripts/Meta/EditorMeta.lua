--- The EmmyLua meta text of the editor: the `reguieditor` table that scripts can use, and the types of the values the editor and the Loader pass around.
--- Save the output of `sm.regui.editorMeta.generateEditorMeta()` as `ReGuiEditor.d.lua`, next to `ReGui.d.lua`, for addons that talk to the editor.
sm.regui.editorMeta = sm.regui.editorMeta or {}

local function createSectionEntry(title)
    return {
        section = title
    }
end

local function createAliasEntry(name, definition)
    return {
        alias = name,
        definition = definition
    }
end

local function createClassEntry(name, parent, fields)
    return {
        class = name,
        parent = parent,
        fields = fields or {}
    }
end

local function createPropertyClass(typeName, fields)
    local propertyFields = { { "type", '"' .. typeName .. '"' } }
    for _, field in ipairs(fields) do
        propertyFields[#propertyFields + 1] = field
    end

    return createClassEntry(
        "ReGuiEditor.Property." .. typeName,
        "ReGuiEditor.Property",
        propertyFields
    )
end

local entries = {
    createSectionEntry("WidgetInfo"),

    --- Type of a property.
    createAliasEntry(
        "ReGuiEditor.PropertyType",
        {
            "String",  "Dropdown", "Integer", "Float", "Boolean", "Color",
            "Vector2", "Vector3",  "UDim",    "UDim2", "Filepath", "Enum"
        }
    ),

    --- A property of a widget in the ReGuiEditor. Properties are used to define the behavior and appearance of widgets in the editor.
    createClassEntry(
        "ReGuiEditor.Property",
        nil,
        {
            --- Name of the property
            { "name",        "string" },
            --- Name of the property to show in the editor
            { "displayName", "string" },
            --- Description of the property
            { "description", "string" },
            --- Type of the property
            { "type",        "ReGuiEditor.PropertyType" },
            --- The values of an "Enum" property, as strings
            { "options",     "string[]?" }
        }
    ),

    --- A property of type "String" in the ReGuiEditor. String properties are used to define text-based values for widgets in the editor.
    createPropertyClass(
        "String",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to "")
            { "default",    "string?" },
            --- Maximum length of the string (defaults to no limit)
            { "maxLength",  "integer?" },
            --- Regular expression that the string must match (defaults to no regex)
            { "regex",      "string?" },
            --- Error message to display if the string does not match the regex (defaults to "Invalid input")
            { "regexError", "string?" }
        }
    ),

    --- A property of type "Dropdown" in the ReGuiEditor. Dropdown properties are used to define a list of options for widgets in the editor.
    createPropertyClass(
        "Dropdown",
        {
            --- Placeholder text to display when no option is selected (defaults to "")
            { "placeholder", "string?" },
            --- List of options for the dropdown
            { "options",     "string[]" },
            --- Default value of the property (defaults to the first option)
            { "default",     "string?" },
            --- Whether to allow custom values (defaults to false)
            { "allowCustom", "boolean?" }
        }
    ),

    --- A property of type "Integer" in the ReGuiEditor. Integer properties are used to define whole number values for widgets in the editor.
    createPropertyClass(
        "Integer",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to 0)
            { "default", "integer?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",     "integer?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",     "integer?" },
            --- Step value for the property (defaults to 1)
            { "step",    "integer?" }
        }
    ),

    --- A property of type "Float" in the ReGuiEditor. Float properties are used to define decimal number values for widgets in the editor.
    createPropertyClass(
        "Float",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to 0.0)
            { "default", "number?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",     "number?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",     "number?" },
            --- Step value for the property (defaults to 0.1)
            { "step",    "number?" }
        }
    ),

    --- A property of type "Boolean" in the ReGuiEditor. Boolean properties are used to define true/false values for widgets in the editor.
    createPropertyClass(
        "Boolean",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to false)
            { "default",    "boolean?" },
            --- Label to display for the true value (defaults to "True")
            { "trueLabel",  "string?" },
            --- Label to display for the false value (defaults to "False")
            { "falseLabel", "string?" }
        }
    ),

    --- A property of type "Color" in the ReGuiEditor. Color properties are used to define color values for widgets in the editor.
    createPropertyClass(
        "Color",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to "#FFFFFF")
            { "default",    "string?" },
            --- Whether to allow alpha values (defaults to false)
            { "allowAlpha", "boolean?" }
        }
    ),

    --- A property of type "Vector2" in the ReGuiEditor. Vector2 properties are used to define 2D vector values for widgets in the editor.
    createPropertyClass(
        "Vector2",
        {
            --- Placeholder text to display when the input is empty (defaults to {x = "", y = ""})
            { "placeholder", "{x: string, y: string}?" },
            --- Default value of the property (defaults to {x = 0, y = 0})
            { "default",     "ReGui.Vector2?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",         "ReGui.Vector2?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",         "ReGui.Vector2?" }
        }
    ),

    --- A property of type "Vector3" in the ReGuiEditor. Vector3 properties are used to define 3D vector values for widgets in the editor.
    createPropertyClass(
        "Vector3",
        {
            --- Placeholder text to display when the input is empty (defaults to {x = "", y = "", z = ""})
            { "placeholder", "{x: string, y: string, z: string}?" },
            --- Default value of the property (defaults to {x = 0, y = 0, z = 0})
            { "default",     "{x: number, y: number, z: number}?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",         "Vec3?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",         "Vec3?" }
        }
    ),

    --- A property of type "UDim" in the ReGuiEditor. UDim properties are used to define UDim values for widgets in the editor.
    createPropertyClass(
        "UDim",
        {
            --- Placeholder text to display when the input is empty (defaults to {scale = "", offset = ""})
            { "placeholder", "{scale: string, offset: string}?" },
            --- Default value of the property (defaults to {scale = 0, offset = 0})
            { "default",     "ReGui.UDim?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",         "ReGui.UDim?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",         "ReGui.UDim?" }
        }
    ),

    --- A property of type "UDim2" in the ReGuiEditor. UDim2 properties are used to define UDim2 values for widgets in the editor.
    createPropertyClass(
        "UDim2",
        {
            --- Placeholder text to display when the input is empty (defaults to {x = {scale = "", offset = ""}, y = {scale = "", offset = ""}})
            { "placeholder", "{x: {scale: string, offset: string}, y: {scale: string, offset: string}}?" },
            --- Default value of the property (defaults to {x = {scale = 0, offset = 0}, y = {scale = 0, offset = 0}})
            { "default",     "ReGui.UDim2?" },
            --- Minimum value of the property (defaults to no minimum)
            { "min",         "ReGui.UDim2?" },
            --- Maximum value of the property (defaults to no maximum)
            { "max",         "ReGui.UDim2?" }
        }
    ),

    --- A property of type "Filepath" in the ReGuiEditor. Filepath properties are used to define file or folder paths for widgets in the editor.
    createPropertyClass(
        "Filepath",
        {
            --- Placeholder text to display when the input is empty (defaults to "")
            { "placeholder", "string?" },
            --- Default value of the property (defaults to "")
            { "default",         "string?" },
            --- Whether to accept files (defaults to true)
            { "acceptsFile",     "boolean?" },
            --- Whether to accept folders (defaults to false)
            { "acceptsFolder",   "boolean?" },
            --- Whether to accept multiple files/folders (defaults to false)
            { "acceptsMultiple", "boolean?" },
            --- List of accepted file extensions (defaults to no restriction)
            { "fileExtensions",  "string[]?" }
        }
    ),

    --- An option of a property of type "Enum" in the ReGuiEditor.
    createClassEntry(
        "ReGuiEditor.Property.EnumOption",
        nil,
        {
            --- Name of the option
            { "name",        "string" },
            --- Description of the option (defaults to "")
            { "description", "string?" },
            --- Value of the option. Defaults to the name of the option if not provided.
            { "value",       "any" }
        }
    ),

    --- A property of type "Enum" in the ReGuiEditor. Enum properties are used to define a list of options for widgets in the editor.
    createPropertyClass(
        "Enum",
        {
            --- Placeholder text to display when no option is selected (defaults to "")
            { "placeholder", "string?" },
            --- List of options for the enum
            { "options",     "ReGuiEditor.Property.EnumOption[]" },
            --- Default value of the property (defaults to the first option)
            { "default",     "string?" }
        }
    ),

    --- A group of properties in the ReGuiEditor. Property groups are used to organize properties for widgets in the editor.
    createClassEntry(
        "ReGuiEditor.PropertyGroup",
        nil,
        {
            --- Name of the property group
            { "name",        "string" },
            --- Name of the property group to show in the editor
            { "displayName", "string" },
            --- Description of the property group
            { "description", "string" },
            --- List of properties in the group
            { "properties",  "ReGuiEditor.Property[]" }
        }
    ),

    --- A widget type in the ReGuiEditor. Widget types are used to define the behavior and appearance of widgets in the editor.
    createClassEntry(
        "ReGuiEditor.WidgetInfo",
        nil,
        {
            --- Name of the widget type
            { "name",        "string" },
            --- Name of the widget type to show in the editor
            { "displayName", "string" },
            --- Description of the widget type
            { "description", "string" },
            --- List of property groups for the widget type
            { "properties",  "ReGuiEditor.PropertyGroup[]" }
        }
    ),

    createSectionEntry("LayoutTreeNode"),

    createClassEntry(
        "ReGuiEditor.LayoutTreeNode",
        nil,
        {
            --- Name of the widget
            { "name",            "string" },
            --- Unique ID of the widget
            { "uniqueId",        "Uuid" },
            --- Type of the widget
            { "type",            "string" },
            --- Name of the type to show in the editor
            { "typeDisplayName", "string" },
            --- List of child widgets
            { "children",        "ReGuiEditor.LayoutTreeNode[]" }
        }
    ),

    createSectionEntry("Custom Properties"),

    createAliasEntry(
        "ReGuiEditor.CustomPropertyType",
        {
            "String", "Float", "Boolean",
            --- A table, like `ContainerData`. The editor edits it as JSON text; the Loader receives a table.
            { "Object" }
        }
    ),

    --- A JsonGui value of a widget that no property of its type covers, like `NeedMouse`.
    createClassEntry(
        "ReGuiEditor.CustomProperty",
        nil,
        {
            --- The JsonGui key
            { "name",  "string" },
            { "type",  "ReGuiEditor.CustomPropertyType" },
            --- The value; the JSON text for an `Object`
            { "value", "string|number|boolean" }
        }
    ),

    createSectionEntry("Widget Properties"),

    createAliasEntry(
        "ReGuiEditor.WidgetPropertiesData",
        "string|string[]|integer|number|boolean|Color|ReGui.Vector2|Vec3|ReGui.UDim|ReGui.UDim2"
    ),

    --- Property values grouped by the name of the class that defines them: group name, then property name, then property value
    createAliasEntry(
        "ReGuiEditor.WidgetProperties",
        "table<string, table<string, ReGuiEditor.WidgetPropertiesData>>"
    )
}

local function appendAlias(lines, entry)
    sm.regui.metaGenerator.appendDescription(lines, sm.regui.docs.get(entry.alias))

    if rawtype(entry.definition) == "string" then
        table.insert(lines, "---@alias " .. entry.alias .. " " .. entry.definition)
        return
    end

    table.insert(lines, "---@alias " .. entry.alias)
    for _, value in ipairs(entry.definition) do
        if rawtype(value) == "string" then
            table.insert(lines, '---| "' .. value .. '"')
        else
            local description = sm.regui.docs.get(entry.alias, value[1])
            table.insert(lines, '---| "' .. value[1] .. '"' .. (description and " " .. description or ""))
        end
    end
end

local function appendClass(lines, entry)
    sm.regui.metaGenerator.appendDescription(lines, sm.regui.docs.get(entry.class))
    table.insert(lines, "---@class " .. entry.class .. (entry.parent and " : " .. entry.parent or ""))

    for _, field in ipairs(entry.fields) do
        local description = sm.regui.docs.get(entry.class, field[1])
        table.insert(lines, "---@field " .. field[1] .. " " .. field[2] .. (description and " " .. description or ""))
    end
end

--- Returns the text of the EmmyLua meta file of the editor.
---@return string meta The text of `ReGuiEditor.d.lua`.
function sm.regui.editorMeta.generateEditorMeta()
    if reguieditor ~= nil then
        sm.regui.docs.generate()
    end

    local lines = { "---@meta", "---@diagnostic disable", "" }

    if reguieditor ~= nil then
        table.insert(lines, "-- REGUIEDITOR --")
        table.insert(lines, "-- Everything the editor offers to scripts through the `reguieditor` table, like `reguieditor.xml.parse`.")
        table.insert(lines, "")
        table.insert(lines, (reguieditor.meta.get():gsub("^%-%-%-@meta\r?\n", ""):gsub("\r?\n$", "")))
        table.insert(lines, "")
        table.insert(lines, "-- TYPES --")
        table.insert(lines, "-- The types of the values the editor and the Loader pass around.")
    end

    for _, entry in ipairs(entries) do
        table.insert(lines, "")

        if entry.section then
            table.insert(lines, "-- " .. entry.section .. " --")
        elseif entry.alias then
            appendAlias(lines, entry)
        else
            appendClass(lines, entry)
        end
    end

    sm.regui.metaGenerator.reportMissingDescriptions(true)
    sm.regui.metaGenerator.reportUnusedDescriptions(true)

    return table.concat(lines, "\n")
end
