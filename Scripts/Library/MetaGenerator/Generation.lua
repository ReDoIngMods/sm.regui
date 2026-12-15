local internal = MetaGenerator.internal

local ARITHMETIC_OPERATORS = internal.ARITHMETIC_OPERATORS
local COMPARISON_OPERATORS = internal.COMPARISON_OPERATORS
local definitionByTable = internal.definitionByTable
local definedTables = internal.definedTables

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
