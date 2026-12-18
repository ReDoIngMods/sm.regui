local components = setmetatable({}, { __mode = "k" })

local UDim = {}
UDim.__type = "UDim"
UDim.__typeid = 60000
UDim.__metatable = "protected"

function UDim:__index(key)
    return components[self][key] or UDim[key]
end

function UDim:__newindex(key, value)
    local values = components[self]
    if values and (key == "scale" or key == "offset") then
        values[key] = value
        return
    end

    error(string.format("Attempt to set invalid property '%s' on UDim.", tostring(key)), 2)
end

function UDim:__tostring()
    return string.format("{<UDim>, scale = %s, offset = %d}", tostring(self.scale), self.offset)
end

sm.regui.arithmetic.defineArithmeticMetamethods(UDim, "scale", "offset")

function UDim:__unm()
    return UDim.new(-self.scale, -self.offset)
end

function UDim:__eq(other)
    return type(other) == "UDim" and self.scale == other.scale and self.offset == other.offset
end

function UDim:__lt(other)
    return self.scale < other.scale or (self.scale == other.scale and self.offset < other.offset)
end

function UDim:__le(other)
    return self.scale < other.scale or (self.scale == other.scale and self.offset <= other.offset)
end

function UDim.new(scale, offset)
    local value = setmetatable({}, UDim)
    components[value] = {
        scale = scale or 0,
        offset = offset or 0
    }

    return value
end

---@param goal ReGui.UDim
---@param alpha number
---@return ReGui.UDim
function UDim:lerp(goal, alpha)
    return UDim.new(
        self.scale + (goal.scale - self.scale) * alpha,
        self.offset + (goal.offset - self.offset) * alpha
    )
end

---@param referenceSize number
---@return number
function UDim:resolve(referenceSize)
    return self.scale * referenceSize + self.offset
end

sm.regui.UDim = UDim

--- A relative scale and absolute pixel offset.
sm.regui.metaGenerator.defineType(sm.regui.UDim, {
    name = "ReGui.UDim",
    fields = {
        { "scale",  "number" },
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
