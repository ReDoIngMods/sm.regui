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

-- ENFORCEMENT --

local function findDefinition(name)
    for _, definition in pairs(definitionByTable) do
        if definition.name == name then
            return definition
        end
    end

    return nil
end

---Returns the runtime types (as `type` names) of a declared type like `number|ReGui.UDim|nil`.
---@param declaredType string The declared type.
---@param optional boolean Whether nil is accepted as well.
---@return string[]|false types The runtime types, or false if the declared type cannot be checked.
function MetaGenerator.getRuntimeTypes(declaredType, optional)
    local runtimeTypes = {}
    for part in declaredType:gmatch("[^|]+") do
        if part == "nil" or PRIMITIVE_TYPES[part] then
            runtimeTypes[#runtimeTypes + 1] = part
        elseif part:sub(-2) == "[]" or part:match("^table<") then
            runtimeTypes[#runtimeTypes + 1] = "table"
        else
            local definition = findDefinition(part)
            local runtimeName = definition and definition.tbl.__type
            if not runtimeName then
                return false
            end

            runtimeTypes[#runtimeTypes + 1] = runtimeName
        end
    end

    if optional then
        runtimeTypes[#runtimeTypes + 1] = "nil"
    end

    return runtimeTypes
end

local function matchesTypes(value, runtimeTypes)
    for _, runtimeType in ipairs(runtimeTypes) do
        if runtimeType == "integer" then
            if type(value) == "number" and math.floor(value) == value then
                return true
            end
        elseif type(value) == runtimeType then
            return true
        end
    end

    return false
end

local function resolveParameters(parameters)
    local resolved = {}
    for index, parameter in ipairs(parameters) do
        resolved[index] = MetaGenerator.getRuntimeTypes(parameter[2], parameter[1]:sub(-1) == "?")
    end

    return resolved
end

local function findMismatch(resolved, arguments)
    for index, runtimeTypes in ipairs(resolved) do
        if runtimeTypes and not matchesTypes(arguments[index], runtimeTypes) then
            return index
        end
    end

    return nil
end

local function enforceFunction(tbl, definition, func)
    local original = tbl[func.name]
    if rawtype(original) ~= "function" then
        error("MetaGenerator: " .. definition.name .. "." .. func.name .. " is declared, but it is not a function.", 0)
    end

    local isMethod = not (func.static or definition.namespace)
    local signatures = { func.parameters or {} }
    for _, overload in ipairs(func.overloads or {}) do
        signatures[#signatures + 1] = overload
    end

    local isChecked = isMethod
    for _, parameters in ipairs(signatures) do
        for _, parameter in ipairs(parameters) do
            isChecked = isChecked or parameter[2] ~= "any"
        end
    end

    if not isChecked then
        return
    end

    local resolvedSignatures = nil
    local offset = isMethod and 1 or 0

    tbl[func.name] = function(...)
        if isMethod then
            ErrorHandler.checkSelf(func.name, (...), tbl.__type, 3)
        end

        if not resolvedSignatures then
            resolvedSignatures = {}
            for index, parameters in ipairs(signatures) do
                resolvedSignatures[index] = resolveParameters(parameters)
            end
        end

        local arguments = { select(offset + 1, ...) }

        local bestMismatch, bestResolved = 0, nil
        for _, resolved in ipairs(resolvedSignatures) do
            local mismatch = findMismatch(resolved, arguments)
            if not mismatch then
                return original(...)
            end

            if mismatch > bestMismatch then
                bestMismatch, bestResolved = mismatch, resolved
            end
        end

        ErrorHandler.checkArgument(func.name, arguments[bestMismatch], bestMismatch + offset, bestResolved[bestMismatch], 3)
    end
end

local function enforceFields(tbl, definition)
    local original = tbl.__newindex
    if #definition.fields == 0 or not original then
        return
    end

    local fields = {}
    for _, field in ipairs(definition.fields) do
        fields[field[1]] = field
    end

    local resolved = {}
    tbl.__newindex = function(self, key, value)
        local field = fields[key]
        if field then
            if resolved[key] == nil then
                resolved[key] = MetaGenerator.getRuntimeTypes(field[2], false)
            end

            if resolved[key] then
                ErrorHandler.checkArgument("__newindex", value, 3, resolved[key], 3)
            end
        end

        return original(self, key, value)
    end
end

local function checkArithmeticOperand(operand, typeName)
    local operandType = type(operand)
    if operandType ~= typeName and operandType ~= "number" then
        error(string.format("attempt to perform arithmetic on a %s value", operandType), 3)
    end
end

local function checkComparisonOperands(left, right, typeName)
    local leftType = type(left)
    local rightType = type(right)
    if leftType == typeName and rightType == typeName then
        return
    end

    if leftType == rightType then
        error(string.format("attempt to compare two %s values", leftType), 3)
    end

    error(string.format("attempt to compare %s with %s", leftType, rightType), 3)
end

local function enforceOperators(tbl)
    local typeName = tbl.__type

    for _, name in ipairs(ARITHMETIC_OPERATORS) do
        local metamethod = "__" .. name
        local original = rawget(tbl, metamethod)
        if original then
            tbl[metamethod] = function(left, right)
                checkArithmeticOperand(left, typeName)
                checkArithmeticOperand(right, typeName)

                return original(left, right)
            end
        end
    end

    local unm = rawget(tbl, "__unm")
    if unm then
        tbl.__unm = function(self)
            ErrorHandler.checkSelf("__unm", self, typeName, 3)

            return unm(self)
        end
    end

    for _, name in ipairs({ "lt", "le" }) do
        local metamethod = "__" .. name
        local original = rawget(tbl, metamethod)
        if original then
            tbl[metamethod] = function(left, right)
                checkComparisonOperands(left, right, typeName)

                return original(left, right)
            end
        end
    end
end

-- DEFINITIONS --

---@class MetaGenerator.TypeDefinition
---@field name string The EmmyLua class name.
---@field description string? What the type is.
---@field fields table[]? The fields as `{ name, type, description? }`. A value assigned to a field must have its type.
---@field functions table[]? The functions as `{ name, description?, static?, deprecated?, overloads?, parameters?, returnType? }`. A call that matches no signature throws.
---@field namespace boolean? Whether the table is reachable from `sm.regui`. All its functions are static.
---@field variable string? The local variable of the declaration. Defaults to the last part of `name`.
---@field fieldDescription string? The description of the field of `sm.regui` that holds the table.
---@field assignTo string? An expression that the declaration is assigned to.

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

-- META --

local function getOperators(tbl, typeName)
    local operators = {}
    for _, name in ipairs(ARITHMETIC_OPERATORS) do
        if rawget(tbl, "__" .. name) then
            operators[#operators + 1] = name .. "(" .. typeName .. "|number): " .. typeName
        end
    end

    if rawget(tbl, "__unm") then
        operators[#operators + 1] = "unm: " .. typeName
    end

    for _, name in ipairs(COMPARISON_OPERATORS) do
        if rawget(tbl, "__" .. name) then
            operators[#operators + 1] = name .. "(" .. typeName .. "): boolean"
        end
    end

    return operators
end

local function checkFunctions(tbl, definition)
    local declared = {}
    for _, func in ipairs(definition.functions) do
        declared[func.name] = true

        if rawtype(rawget(tbl, func.name)) ~= "function" then
            error("MetaGenerator: " .. definition.name .. "." .. func.name .. " is declared, but it is not a function.", 0)
        end
    end

    for key, value in pairs(tbl) do
        if rawtype(key) == "string" and rawtype(value) == "function" and key:sub(1, 2) ~= "__" and not declared[key] then
            error("MetaGenerator: " .. definition.name .. "." .. key .. " is not declared. Call MetaGenerator.defineFunction for it.", 0)
        end
    end
end

local function describeConstructors(definition, path)
    local names = {}
    for _, func in ipairs(definition.functions) do
        if func.static and func.returnType == definition.name then
            names[#names + 1] = func.name
        end
    end

    if #names == 0 then
        return nil
    end

    local parts = { "`" .. path .. "." .. names[1] .. "`" }
    for index = 2, #names do
        parts[#parts + 1] = "`" .. names[index] .. "`"
    end

    local text = parts[1]
    if #parts > 1 then
        text = table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
    end

    return "Creates `" .. definition.name .. "` values, with " .. text .. "."
end

local function getNamespaceFields()
    local keys = {}
    for key, value in pairs(sm.regui) do
        if rawtype(key) == "string" and definitionByTable[value] then
            keys[#keys + 1] = key
        end
    end

    table.sort(keys)

    local fields = {}
    for _, key in ipairs(keys) do
        local definition = definitionByTable[sm.regui[key]]
        fields[#fields + 1] = {
            key,
            definition.name,
            definition.fieldDescription or describeConstructors(definition, "sm.regui." .. key)
        }
    end

    return fields
end

local function appendDefinition(lines, tbl, definition)
    checkFunctions(tbl, definition)

    MetaGenerator.appendDescription(lines, definition.description)
    table.insert(lines, "---@class " .. definition.name)

    local fields = definition.fields
    if tbl == sm.regui then
        fields = getNamespaceFields()
    end

    for _, field in ipairs(fields) do
        local line = "---@field " .. field[1] .. " " .. field[2]
        if field[3] then
            line = line .. " " .. field[3]
        end

        table.insert(lines, line)
    end

    for _, operator in ipairs(getOperators(tbl, definition.name)) do
        table.insert(lines, "---@operator " .. operator)
    end

    table.insert(lines, "local " .. definition.variable .. " = {}")

    for _, func in ipairs(definition.functions) do
        local separator = (func.static or definition.namespace) and "." or ":"
        local declaration = {}
        for key, value in pairs(func) do
            declaration[key] = value
        end

        declaration.separator = separator
        MetaGenerator.appendFunction(lines, definition.variable, declaration)
    end

    if definition.assignTo then
        table.insert(lines, "")
        table.insert(lines, definition.assignTo .. " = " .. definition.variable)
    end
end

local function appendSection(lines, title, description, wantNamespace)
    local first = true
    for _, tbl in ipairs(definedTables) do
        local definition = definitionByTable[tbl]
        if (definition.namespace == true) == wantNamespace then
            if first then
                table.insert(lines, "-- " .. title .. " --")
                table.insert(lines, "-- " .. description)
                first = false
            end

            table.insert(lines, "")
            appendDefinition(lines, tbl, definition)
        end
    end

    if not first then
        table.insert(lines, "")
    end
end

---Returns the text of the EmmyLua meta file of the whole library.
---@return string meta The text of `ReGui.d.lua`.
function MetaGenerator.generate()
    local lines = { "---@meta", "---@diagnostic disable", "" }

    appendSection(lines, "NAMESPACE", "Everything reachable from `sm.regui`.", true)
    appendSection(lines, "USERDATA", "The types that the namespace creates and returns.", false)

    table.insert(lines, "-- INSTANCES --")
    table.insert(lines, "-- Instances, instance classes and every class that is defined, widgets included.")
    table.insert(lines, "")
    table.insert(lines, InstanceManager.generateMeta())

    return table.concat(lines, "\n")
end
