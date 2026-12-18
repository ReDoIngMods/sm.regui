local propertyValues = {}
sm.regui.propertyValues = propertyValues

--- The plain tables a `.regui` file and the editor hold for the values of a property, by type:
--- UDim {scale, offset}, UDim2 {x = UDim, y = UDim}, Vector2 {x, y}, Vector3 {x, y, z} and Color {r, g, b, a}.
---@type table<string, fun(data: table): any>
local decoders = {
    UDim = function(data)
        return sm.regui.UDim.new(data.scale, data.offset)
    end,

    UDim2 = function(data)
        local x = data.x or data.width
        local y = data.y or data.height

        return sm.regui.UDim2.new(x.scale, x.offset, y.scale, y.offset)
    end,

    Vector2 = function(data)
        return sm.regui.Vector2.new(data.x, data.y)
    end,

    Vector3 = function(data)
        return sm.vec3.new(data.x, data.y, data.z)
    end,

    Color = function(data)
        return sm.color.new(data.r, data.g, data.b, data.a)
    end
}

---@type table<string, fun(value: any): table>
local encoders = {
    UDim = function(value)
        return {
            scale = value.scale,
            offset = value.offset
        }
    end,

    UDim2 = function(value)
        return {
            x = {
                scale = value.x.scale,
                offset = value.x.offset
            },
            y = {
                scale = value.y.scale,
                offset = value.y.offset
            }
        }
    end,

    Vector2 = function(value)
        return {
            x = value.x,
            y = value.y
        }
    end,

    Vector3 = function(value)
        return {
            x = value.x,
            y = value.y,
            z = value.z
        }
    end,

    Color = function(value)
        return {
            r = value.r,
            g = value.g,
            b = value.b,
            a = value.a
        }
    end
}

decoders.Vec3 = decoders.Vector3
encoders.Vec3 = encoders.Vector3

--- Finds the definition of a property in a class or the classes it inherits from.
---@param instanceClass InstanceClass
---@param name string
---@return table? definition
function propertyValues.findPropertyDefinition(instanceClass, name)
    while instanceClass do
        local definition = instanceClass.propertyDefinitions[name]
        if definition then
            return definition
        end

        instanceClass = instanceClass.baseClass
    end

    return nil
end

--- Turns the plain table of a file or the editor into the value a property holds. Anything that is not a table, or has no type to convert, is returned as it is.
---@param types string[] The types the property accepts.
---@param data any
---@return any value
function propertyValues.decodePropertyValue(types, data)
    if rawtype(data) ~= "table" then
        return data
    end

    for _, typeName in ipairs(types) do
        local decoder = decoders[typeName]
        if decoder then
            return decoder(data)
        end
    end

    return data
end

--- Turns the value a property holds into the plain table a file holds; the reverse of `decode`.
---@param types string[] The types the property accepts.
---@param value any
---@return any data
function propertyValues.encodePropertyValue(types, value)
    for _, typeName in ipairs(types) do
        local encoder = encoders[typeName]
        if encoder then
            return encoder(value)
        end
    end

    return value
end
