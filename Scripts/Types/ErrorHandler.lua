sm.regui.errorHandler = {}

---Whether the value is of the type. An `integer` has to be a whole number.
---@param value any
---@param expectedType string
---@return boolean
local function isOfType(value, expectedType)
    if expectedType == "integer" then
        return rawtype(value) == "number" and math.floor(value) == value
    end

    return rawtype(value) == expectedType
end

---Throws unless the argument is one of the expected types, and returns it.
---@param funcName string
---@param argument any
---@param argumentIndex integer
---@param expectedTypes string|string[]
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
---@return any argument
function sm.regui.errorHandler.checkArgumentType(funcName, argument, argumentIndex, expectedTypes, level)
    assert(rawtype(funcName) == "string", "funcName must be a string")
    assert(rawtype(argumentIndex) == "number", "argumentIndex must be a number")
    assert(rawtype(expectedTypes) == "string" or rawtype(expectedTypes) == "table", "expectedTypes must be a string or a table")

    local typeList = rawtype(expectedTypes) == "string" and { expectedTypes } or expectedTypes
    ---@cast typeList string[]

    for _, expectedType in ipairs(typeList) do
        if isOfType(argument, expectedType) then
            return argument
        end
    end

    error(string.format("bad argument #%d to '%s' (%s expected, got %s)", argumentIndex, funcName, table.concat(typeList, " or "), rawtype(argument)), level or 2)
end

---Throws when a function of one environment is called from the other.
---@param funcName string
---@param expectedEnvironment "server"|"client"
---@param isCallback boolean?
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function sm.regui.errorHandler.checkCallEnvironment(funcName, expectedEnvironment, isCallback, level)
    assert(rawtype(funcName) == "string", "funcName must be a string")
    assert(expectedEnvironment == "server" or expectedEnvironment == "client", "expectedEnvironment must be 'server' or 'client'")

    if expectedEnvironment == "server" == sm.isServerMode() then
        return
    end

    local gotEnvironment = expectedEnvironment == "server" and "client" or "server"
    error(string.format("Sandbox violation: calling %s function from %s%s.", expectedEnvironment, gotEnvironment, isCallback and " callback" or ""), level or 2)
end

---Throws unless `self` is a table of the expected type, like when a method is called with `.` instead of `:`.
---@param funcName string
---@param self table
---@param expectedType string
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function sm.regui.errorHandler.checkSelfType(funcName, self, expectedType, level)
    assert(rawtype(funcName) == "string", "funcName must be a string")
    assert(rawtype(expectedType) == "string", "expectedType must be a string")

    if rawtype(self) == "table" and self.__type == expectedType then
        return
    end

    local gotType = rawtype(self) == "table" and tostring(self.__type) or rawtype(self)
    error(string.format("calling '%s' on bad self (%s expected, got %s)", funcName, expectedType, gotType), level or 2)
end

---Throws a bad-argument error with the message unless the condition holds.
---@param funcName string
---@param condition boolean
---@param argumentIndex integer?
---@param message string
---@param level integer? The stack level of the error, counted from the caller of this function. Defaults to 2.
function sm.regui.errorHandler.checkArgumentCondition(funcName, condition, argumentIndex, message, level)
    assert(rawtype(funcName) == "string", "funcName must be a string")
    assert(rawtype(condition) == "boolean", "condition must be a boolean")
    assert(argumentIndex == nil or rawtype(argumentIndex) == "number", "argumentIndex must be a number or nil")
    assert(message == nil or rawtype(message) == "string", "message must be a string or nil")

    if condition then
        return
    end

    if argumentIndex then
        error(string.format("bad argument #%d to '%s' (%s)", argumentIndex, funcName, message), level or 2)
    end

    error(string.format("bad argument to '%s' (%s)", funcName, message), level or 2)
end
