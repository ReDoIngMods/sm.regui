---Generates the EmmyLua meta file and checks the arguments of the tables it describes.
---Save the output of `sm.regui.instances.generateMeta()` as `ReGui.d.lua`.
MetaGenerator = MetaGenerator or {}

local ARITHMETIC_OPERATORS = { "add", "sub", "mul", "div", "mod", "pow" }
local COMPARISON_OPERATORS = { "eq", "lt", "le" }

local PRIMITIVE_TYPES = {
    number = true,
    integer = true,
    string = true,
    boolean = true,
    table = true,
    ["function"] = true,
    userdata = true,
    thread = true
}

local definitionByTable = {}
local definedTables = {}

MetaGenerator.internal = {
    ARITHMETIC_OPERATORS = ARITHMETIC_OPERATORS,
    COMPARISON_OPERATORS = COMPARISON_OPERATORS,
    PRIMITIVE_TYPES = PRIMITIVE_TYPES,
    definitionByTable = definitionByTable,
    definedTables = definedTables
}

local internal = MetaGenerator.internal

---Appends a description as comment lines, unless it is empty.
---@param lines string[] The lines of the meta file.
---@param description string|nil The description to append.
function MetaGenerator.appendDescription(lines, description)
    if description == nil then
        return
    end

    description = description:gsub("\r\n?", "\n"):gsub("\n+$", "")
    if description == "" then
        return
    end

    for line in (description .. "\n"):gmatch("(.-)\n") do
        table.insert(lines, line == "" and "---" or "---" .. line)
    end
end

---Joins runtime type names into an EmmyLua type, naming the defined userdata types in full.
---@param types string[] The runtime type names.
---@return string type The EmmyLua type.
function MetaGenerator.formatTypes(types)
    local fullNames = {}
    for tbl, definition in pairs(definitionByTable) do
        local runtimeName = rawget(tbl, "__type")
        if runtimeName then
            fullNames[runtimeName] = definition.name
        end
    end

    local names = {}
    for index, typeName in ipairs(types) do
        names[index] = fullNames[typeName] or typeName
    end

    return table.concat(names, "|")
end

---Appends a documented function declaration.
---@param lines string[] The lines of the meta file.
---@param owner string The local variable that holds the function.
---@param definition table The name, description, deprecated, overloads, parameters, returnType and separator of the function.
function MetaGenerator.appendFunction(lines, owner, definition)
    if #lines > 0 then
        table.insert(lines, "")
    end

    MetaGenerator.appendDescription(lines, definition.description)

    if definition.deprecated then
        table.insert(lines, "---@deprecated " .. definition.deprecated)
    end

    for _, overload in ipairs(definition.overloads or {}) do
        local parameters = {}
        for _, parameter in ipairs(overload) do
            local name, optional = parameter[1]:gsub("%?$", "")
            parameters[#parameters + 1] = name .. (optional > 0 and "?" or "") .. ": " .. parameter[2]
        end

        local signature = "fun(" .. table.concat(parameters, ", ") .. ")"
        if definition.returnType then
            signature = signature .. ": " .. definition.returnType
        end

        table.insert(lines, "---@overload " .. signature)
    end

    local parameterNames = {}
    for _, parameter in ipairs(definition.parameters or {}) do
        local line = "---@param " .. parameter[1] .. " " .. parameter[2]
        if parameter[3] then
            line = line .. " " .. parameter[3]
        end

        table.insert(lines, line)
        parameterNames[#parameterNames + 1] = (parameter[1]:gsub("%?$", ""))
    end

    if definition.returnType then
        table.insert(lines, "---@return " .. definition.returnType)
    end

    table.insert(lines, "function " .. owner .. (definition.separator or ":") .. definition.name .. "(" .. table.concat(parameterNames, ", ") .. ") end")
end

dofile("$CONTENT_DATA/Scripts/Library/MetaGenerator/Enforcement.lua")

local enforceFunction = internal.enforceFunction
local enforceFields = internal.enforceFields
local enforceOperators = internal.enforceOperators

---Describes a table of the library, and enforces the declaration on it.
---@param tbl table The table that is described.
---@param definition MetaGenerator.TypeDefinition The declaration of the table.
function MetaGenerator.defineType(tbl, definition)
    definition.tbl = tbl
    definition.fields = definition.fields or {}
    definition.functions = definition.functions or {}
    definition.variable = definition.variable or definition.name:match("[^%.]+$")

    definitionByTable[tbl] = definition
    definedTables[#definedTables + 1] = tbl

    for _, func in ipairs(definition.functions) do
        enforceFunction(tbl, definition, func)
    end

    if tbl.__type then
        enforceFields(tbl, definition)
        enforceOperators(tbl)
    end
end

---Adds a function to a table that was defined with `defineType`.
---@param tbl table The table that was defined.
---@param definition table The function, as in `MetaGenerator.TypeDefinition`.
function MetaGenerator.defineFunction(tbl, definition)
    table.insert(definitionByTable[tbl].functions, definition)
    enforceFunction(tbl, definitionByTable[tbl], definition)
end

MetaGenerator.defineType(sm.regui, {
    name = "ReGui",
    description = "ReGui is a GUI library built on top of JsonGui. Everything it offers lives in `sm.regui`.",
    namespace = true,
    assignTo = "sm.regui"
})

dofile("$CONTENT_DATA/Scripts/Library/MetaGenerator/Generation.lua")
