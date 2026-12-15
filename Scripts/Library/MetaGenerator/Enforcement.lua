local internal = MetaGenerator.internal

local PRIMITIVE_TYPES = internal.PRIMITIVE_TYPES
local ARITHMETIC_OPERATORS = internal.ARITHMETIC_OPERATORS
local definitionByTable = internal.definitionByTable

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

internal.enforceFunction = enforceFunction
internal.enforceFields = enforceFields
internal.enforceOperators = enforceOperators
