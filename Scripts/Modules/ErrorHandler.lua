local error = error
local assert = assert
local type = type
local ipairs = ipairs

local math_floor = math.floor

local table_concat = table.concat

local string_format = string.format

local sm_isServerMode = sm.isServerMode

ErrorHandler = {}

---@param funcName string
---@param argument any
---@param argumentIndex integer
---@param expectedTypes string|string[]
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function ErrorHandler.checkArgument(funcName, argument, argumentIndex, expectedTypes, level)
    assert(type(funcName) == "string", "funcName must be a string")
    assert(type(argumentIndex) == "number", "argumentIndex must be a number")
    assert(type(expectedTypes) == "string" or type(expectedTypes) == "table", "expectedTypes must be a string or a table")

    if type(expectedTypes) == "string" then
        expectedTypes = { expectedTypes }
    end

    local value = argument
    for _, expectedType in ipairs(expectedTypes) do
        local isMatch = false
        if expectedType == "integer" or expectedType == "number" then
            if type(argument) == "number" then
                if expectedType == "integer" then
                    local oldArgument = argument
                    argument = math_floor(argument)

                    isMatch = argument == oldArgument
                else
                    isMatch = true
                end
            end
        else
            isMatch = type(argument) == expectedType
        end

        if isMatch then
            return value
        end
    end

    error(string_format("bad argument #%d to '%s' (%s expected, got %s)", argumentIndex, funcName, table_concat(expectedTypes, " or "), type(argument)), level or 2)
end

---@param funcName string
---@param expectedEnvironment "server"|"client"
---@param isCallback boolean?
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function ErrorHandler.checkEnvironment(funcName, expectedEnvironment, isCallback, level)
    assert(type(funcName) == "string", "funcName must be a string")
    assert(expectedEnvironment == "server" or expectedEnvironment == "client", "expectedEnvironment must be 'server' or 'client'")

    if expectedEnvironment == "server" == sm_isServerMode() then
        return
    end

    local gotEnvironment = expectedEnvironment == "server" and "client" or "server"
    error(string_format("Sandbox violation: calling %s function from %s%s.", expectedEnvironment, gotEnvironment, isCallback and "" or " callback"), level or 2)
end

---@param funcName string
---@param self table
---@param expectedType string
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function ErrorHandler.checkSelf(funcName, self, expectedType, level)
    assert(type(funcName) == "string", "funcName must be a string")
    assert(type(expectedType) == "string", "expectedType must be a string")

    if rawtype(self) == "table" and self.__type == expectedType then
        return
    end

    local got = type(self) == "table" and tostring(self.__type) or type(self)
    error(string_format("calling '%s' on bad self (%s expected, got %s)", funcName, expectedType, got), level or 2)
end

---@param funcName string
---@param condition boolean
---@param argumentIndex integer?
---@param message string
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function ErrorHandler.checkCondition(funcName, condition, argumentIndex, message, level)
    assert(type(funcName) == "string", "funcName must be a string")
    assert(type(condition) == "boolean", "condition must be a boolean")
    assert(argumentIndex == nil or type(argumentIndex) == "number", "argumentIndex must be a number or nil")
    assert(message == nil or type(message) == "string", "message must be a string or nil")

    if condition then
        return
    end

    if argumentIndex then
        error(string_format("bad argument #%d to '%s' (%s)", argumentIndex, funcName, message), level or 2)
    else
        error(string_format("bad argument to '%s' (%s)", funcName, message), level or 2)
    end
end