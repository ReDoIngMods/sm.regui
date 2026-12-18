sm.regui.tableToMetatable = sm.regui.tableToMetatable or class({__mode = "k"})()

---@diagnostic disable-next-line: lowercase-global
rawtype = rawtype or type

---
---Returns the type of its only argument, coded as a string. The possible results of this function are `"nil"` (a string, not the value `nil`), `"number"`, `"string"`, `"boolean"`, `"table"`, `"function"`, `"thread"`, and `"userdata"`.
---
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-type"])
---
---@param v any
---@return type type
---@nodiscard
function type(v)
    local realType = rawtype(v)
    if realType ~= "table" then
        return realType
    end

    local metatable = sm.regui.tableToMetatable[v]
    return metatable and (metatable.__type or realType) or realType
end

---@diagnostic disable-next-line: lowercase-global
rawenumType = rawenumType or enumType

---Returns the type of an object as an enum integer. This includes standard Lua types and userdata types specific to this API.
---@param object any # The object instance.
---@return integer # The object type.
function enumType(object)
    local realType = rawenumType(object)
    if realType ~= 5 then
        return realType
    end

    local metatable = sm.regui.tableToMetatable[object]
    return metatable and (metatable.__type or realType) or realType
end

---
---Sets the metatable for the given table. If `metatable` is `nil`, removes the metatable of the given table. If the original metatable has a `__metatable` field, raises an error.
---
---This function returns `table`.
---
---To change the metatable of other types from Lua code, you must use the debug library ([§6.10](command:extension.lua.doc?["en-us/51/manual.html/6.10"])).
---
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-setmetatable"])
---
---@param table      table
---@param metatable? metatable|table
---@return table
function setmetatable(table, metatable)
    assert(rawtype(table) == "table", "bad argument #1 to 'setmetatable' (table expected, got " .. type(table) .. ")")
    assert(metatable == nil or rawtype(metatable) == "table", "bad argument #2 to 'setmetatable' (table or nil expected, got " .. type(metatable) .. ")")

    local existing = sm.regui.tableToMetatable[table]
    if metatable == nil then
        if not existing then
            return table
        end

        assert(existing.__metatable == nil, "cannot change a protected metatable")

        sm.regui.tableToMetatable[table] = nil
        return table
    end

    if existing then
        assert(existing.__metatable == nil, "cannot change a protected metatable")

        local newMetatable = {}
        for key, value in pairs(metatable) do
            newMetatable[key] = value
        end

        local keys = {}
        for key in pairs(existing) do
            keys[#keys + 1] = key
        end

        for _, key in ipairs(keys) do
            existing[key] = nil
        end

        for key, value in pairs(newMetatable) do
            existing[key] = value
        end

        return table
    end

    local createdMetatable = class(metatable)
    createdMetatable.__index = metatable.__index

    local output = createdMetatable()
    sm.regui.tableToMetatable[output] = createdMetatable

    local oldNewIndex = createdMetatable.__newindex
    createdMetatable.__newindex = nil

    for key, value in pairs(table) do
        output[key] = value
    end

    createdMetatable.__newindex = oldNewIndex

    return output
end

---
---If object does not have a metatable, returns nil. Otherwise, if the object's metatable has a __metatable field, returns the associated value. Otherwise, returns the metatable of the given object.
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-getmetatable"])
---
---@param object any
---@return table|nil metatable
---@nodiscard
function getmetatable(object)
    assert(rawtype(object) == "table", "bad argument #1 to 'getmetatable' (table expected, got " .. type(object) .. ")")

    local metatable = sm.regui.tableToMetatable[object]
    if not metatable then
        return nil
    end

    local protected = metatable.__metatable
    if protected ~= nil then
        return protected
    end

    return metatable
end

---
---Gets the real value of `table[index]`, without invoking the `__index` metamethod.
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-rawget"])
---
---@param table table
---@param index any
---@return any
---@nodiscard
function rawget(table, index)
    assert(rawtype(table) == "table", "bad argument #1 to 'rawget' (table expected, got " .. type(table) .. ")")

    assert(index ~= nil, "table index is nil")
    assert(not (rawtype(index) == "number" and index ~= index), "table index is NaN")

    local metatable = sm.regui.tableToMetatable[table]
    if not metatable then
        return table[index]
    end

    local oldIndex = metatable.__index
    metatable.__index = nil
    local success, value = pcall(function() return table[index] end)
    metatable.__index = oldIndex

    if not success then
        error(value, 2)
    end

    return value
end

---
---Returns the length of the object `v`, without invoking the `__len` metamethod.
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-rawlen"])
---
---@param v table|string
---@return integer len
---@nodiscard
function rawlen(v)
    local valueType = rawtype(v)
    assert(valueType == "table" or valueType == "string", "bad argument #1 to 'rawlen' (table or string expected, got " .. type(v) .. ")")

    if valueType == "string" then
        return #v
    end

    local metatable = sm.regui.tableToMetatable[v]
    if not metatable then
        return #v
    end

    local oldLen = metatable.__len
    metatable.__len = nil
    local success, length = pcall(function() return #v end)
    metatable.__len = oldLen

    if not success then
        error(length, 2)
    end

    return length
end

---
---Sets the real value of `table[index]` to `value`, without using the `__newindex` metavalue. `table` must be a table, `index` any value different from `nil` and `NaN`, and `value` any Lua value.
---This function returns `table`.
---
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-rawset"])
---
---@param table table
---@param index any
---@param value any
---@return table
function rawset(table, index, value)
    assert(rawtype(table) == "table", "bad argument #1 to 'rawset' (table expected, got " .. type(table) .. ")")

    assert(index ~= nil, "table index is nil")
    assert(not (rawtype(index) == "number" and index ~= index), "table index is NaN")

    local metatable = sm.regui.tableToMetatable[table]
    if not metatable then
        table[index] = value
        return table
    end

    local oldNewIndex = metatable.__newindex
    metatable.__newindex = nil
    local success, err = pcall(function() table[index] = value end)
    metatable.__newindex = oldNewIndex

    if not success then
        error(err, 2)
    end

    return table
end

---
---Checks whether v1 is equal to v2, without invoking the `__eq` metamethod.
---
---[View documents](command:extension.lua.doc?["en-us/51/manual.html/pdf-rawequal"])
---
---@param v1 any
---@param v2 any
---@return boolean
---@nodiscard
function rawequal(v1, v2)
    local mt1 = rawtype(v1) == "table" and sm.regui.tableToMetatable[v1]
    local mt2 = rawtype(v2) == "table" and sm.regui.tableToMetatable[v2]

    if not mt1 and not mt2 then
        return v1 == v2
    end

    local oldEq1 = mt1 and mt1.__eq
    local oldEq2 = mt2 and mt2 ~= mt1 and mt2.__eq

    if mt1 then
        mt1.__eq = nil
    end

    if mt2 and mt2 ~= mt1 then
        mt2.__eq = nil
    end

    local success, result = pcall(function()
        return v1 == v2
    end)

    if mt1 then
        mt1.__eq = oldEq1
    end

    if mt2 and mt2 ~= mt1 then
        mt2.__eq = oldEq2
    end

    if not success then
        error(result, 2)
    end

    return result
end

sm.regui.type = type
sm.regui.enumType = enumType

--- Like the global `type`, but returns the class name of an instance or an instance class instead of `"table"`.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "type",
    parameters = { { "v", "any" } },
    returnType = "type"
})

--- Like the global `enumType`, but understands the tables ReGui creates.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "enumType",
    parameters = { { "object", "any" } },
    returnType = "integer"
})
