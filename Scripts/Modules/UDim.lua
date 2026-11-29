local components = setmetatable({}, { __mode = "k" })

local UDim = {}

UDim.__type = "UDim"
UDim.__typeid = 60000
UDim.__metatable = "protected"

UDim.__index = function(self, key)
    return components[self][key] or UDim[key]
end
UDim.__newindex = function(self, key, value)
    local values = components[self]
    if values and (key == "scale" or key == "offset") then
        values[key] = value
        return
    end

    error(string_format("Attempt to set invalid property '%s' on UDim.", tostring(key)), 2)
end
UDim.__tostring = function(self)
    return string.format("{<UDim>, scale = %s, offset = %d}", tostring(self.scale), self.offset)
end

Arithmetic.define(UDim, "scale", "offset")

UDim.__unm = function(self)
    return UDim.new(-self.scale, -self.offset)
end
UDim.__eq = function(left, right)
    return type(left) == "UDim" and type(right) == "UDim" and left.scale == right.scale and left.offset == right.offset
end
UDim.__lt = function(left, right)
    return left.scale < right.scale or (left.scale == right.scale and left.offset < right.offset)
end
UDim.__le = function(left, right)
    return left.scale < right.scale or (left.scale == right.scale and left.offset <= right.offset)
end

function UDim.new(scale, offset)
    if not offset then offset = 0 end
    if not scale then scale = 0 end

    local value = setmetatable({}, UDim)
    components[value] = {
        scale = scale,
        offset = offset
    }

    return value
end

function UDim:lerp(goal, alpha)
    return UDim.new(
        self.scale + (goal.scale - self.scale) * alpha,
        self.offset + (goal.offset - self.offset) * alpha
    )
end

function UDim:resolve(referenceSize)
    return self.scale * referenceSize + self.offset
end

MetaGenerator.defineType(UDim, {
    name = "ReGui.UDim",
    description = "A relative scale and absolute pixel offset.",
    fields = {
        { "scale", "number" },
        { "offset", "number" }
    },
    functions = {
        {
            name = "new",
            static = true,
            parameters = { { "scale?", "number" }, { "offset?", "number" } },
            returnType = "ReGui.UDim"
        },
        {
            name = "lerp",
            parameters = { { "goal", "ReGui.UDim" }, { "alpha", "number" } },
            returnType = "ReGui.UDim"
        },
        {
            name = "resolve",
            parameters = { { "referenceSize", "number" } },
            returnType = "number"
        }
    }
})

sm.regui.UDim = UDim