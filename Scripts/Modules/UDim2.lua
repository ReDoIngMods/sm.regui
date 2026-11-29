local UDim = sm.regui.UDim

local UDim2 = {}

local components = setmetatable({}, { __mode = "k" })

UDim2.__type = "UDim2"
UDim2.__typeid = 60001
UDim2.__metatable = "protected"
UDim2.__index = function(self, key)
    return components[self][key] or UDim2[key]
end
UDim2.__newindex = function(self, key, value)
    local values = components[self]
    if values and (key == "x" or key == "y") then
        values[key] = value
        return
    end

    error(string_format("Attempt to set invalid property '%s' on UDim2.", tostring(key)), 2)
end
UDim2.__tostring = function(self)
    return string.format("{<UDim2>, x = %s, y = %s}", tostring(self.x), tostring(self.y))
end

Arithmetic.define(UDim2, "x", "y")

UDim2.__unm = function(self)
    return UDim2.new(-self.x, -self.y)
end
UDim2.__eq = function(left, right)
    return type(left) == "UDim2"
        and type(right) == "UDim2"
        and left.x == right.x
        and left.y == right.y
end
UDim2.__lt = function(left, right)
    return left.x < right.x or (left.x == right.x and left.y < right.y)
end
UDim2.__le = function(left, right)
    return left.x < right.x or (left.x == right.x and left.y <= right.y)
end

local function newUDim2(x, y)
    local value = setmetatable({}, UDim2)
    components[value] = {
        x = x,
        y = y
    }

    return value
end

function UDim2.new(xScale, xOffset, yScale, yOffset)
    if type(xScale) == "UDim" then
        return newUDim2(xScale, xOffset)
    end

    return newUDim2(
        UDim.new(xScale, xOffset),
        UDim.new(yScale, yOffset)
    )
end

function UDim2.fromScale(xScale, yScale)
    return UDim2.new(xScale, 0, yScale, 0)
end

function UDim2.fromOffset(xOffset, yOffset)
    return UDim2.new(0, xOffset, 0, yOffset)
end

function UDim2:lerp(goal, alpha)
    return UDim2.new(
        self.x:lerp(goal.x, alpha),
        self.y:lerp(goal.y, alpha)
    )
end

function UDim2:resolve(screenWidth, screenHeight)
    return self.x:resolve(screenWidth), self.y:resolve(screenHeight)
end

MetaGenerator.defineType(UDim2, {
    name = "ReGui.UDim2",
    description = "A pair of UDim values for the horizontal and vertical axes.",
    fields = {
        { "x", "ReGui.UDim" },
        { "y", "ReGui.UDim" }
    },
    functions = {
        {
            name = "new",
            static = true,
            overloads = { { { "x", "ReGui.UDim" }, { "y", "ReGui.UDim" } } },
            parameters = {
                { "xScale?", "number" },
                { "xOffset?", "number" },
                { "yScale?", "number" },
                { "yOffset?", "number" }
            },
            returnType = "ReGui.UDim2"
        },
        {
            name = "fromScale",
            static = true,
            parameters = { { "xScale?", "number" }, { "yScale?", "number" } },
            returnType = "ReGui.UDim2"
        },
        {
            name = "fromOffset",
            static = true,
            parameters = { { "xOffset?", "number" }, { "yOffset?", "number" } },
            returnType = "ReGui.UDim2"
        },
        {
            name = "lerp",
            parameters = { { "goal", "ReGui.UDim2" }, { "alpha", "number" } },
            returnType = "ReGui.UDim2"
        },
        {
            name = "resolve",
            description = "Returns the resolved horizontal and vertical size in pixels.",
            parameters = { { "screenWidth", "number" }, { "screenHeight", "number" } },
            returnType = "number, number"
        }
    }
})

sm.regui.UDim2 = UDim2
