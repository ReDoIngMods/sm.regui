local components = setmetatable({}, { __mode = "k" })

local UDim2 = {}
UDim2.__type = "UDim2"
UDim2.__typeid = 60001
UDim2.__metatable = "protected"

function UDim2:__index(key)
    return components[self][key] or UDim2[key]
end

function UDim2:__newindex(key, value)
    local values = components[self]
    if values and (key == "x" or key == "y") then
        values[key] = value
        return
    end

    error(string.format("Attempt to set invalid property '%s' on UDim2.", tostring(key)), 2)
end

function UDim2:__tostring()
    return string.format("{<UDim2>, x = %s, y = %s}", tostring(self.x), tostring(self.y))
end

function UDim2:__unm()
    return UDim2.new(-self.x, -self.y)
end

function UDim2:__eq(other)
    return type(other) == "UDim2" and self.x == other.x and self.y == other.y
end

function UDim2:__lt(other)
    return self.x < other.x or (self.x == other.x and self.y < other.y)
end

function UDim2:__le(other)
    return self.x < other.x or (self.x == other.x and self.y <= other.y)
end

sm.regui.arithmetic.defineArithmeticMetamethods(UDim2, "x", "y")

---Either two UDim values, or the four numbers that make them.
---@param xScale ReGui.UDim|number?
---@param xOffset ReGui.UDim|number?
---@param yScale number?
---@param yOffset number?
---@return ReGui.UDim2
function UDim2.new(xScale, xOffset, yScale, yOffset)
    local x, y = xScale, xOffset
    if type(xScale) ~= "UDim" then
        x = sm.regui.UDim.new(xScale --[[@as number?]], xOffset --[[@as number?]])
        y = sm.regui.UDim.new(yScale, yOffset)
    end

    local value = setmetatable({}, UDim2)
    components[value] = {
        x = x,
        y = y
    }

    return value
end

---@param xScale number?
---@param yScale number?
---@return ReGui.UDim2
function UDim2.fromScale(xScale, yScale)
    return UDim2.new(xScale, 0, yScale, 0)
end

---@param xOffset number?
---@param yOffset number?
---@return ReGui.UDim2
function UDim2.fromOffset(xOffset, yOffset)
    return UDim2.new(0, xOffset, 0, yOffset)
end

---@param goal ReGui.UDim2
---@param alpha number
---@return ReGui.UDim2
function UDim2:lerp(goal, alpha)
    return UDim2.new(
        self.x:lerp(goal.x, alpha),
        self.y:lerp(goal.y, alpha)
    )
end

---Returns the resolved horizontal and vertical size in pixels.
---@param screenWidth number|ReGui.Vector2 The width in pixels, or a `Vector2` with both sizes.
---@param screenHeight? number The height in pixels. Not used with a `Vector2`.
---@return number, number
function UDim2:resolve(screenWidth, screenHeight)
    if type(screenWidth) == "Vector2" then
        return self.x:resolve(screenWidth.x), self.y:resolve(screenWidth.y)
    end

    return self.x:resolve(screenWidth), self.y:resolve(screenHeight)
end

sm.regui.UDim2 = UDim2

--- A pair of UDim values for the horizontal and vertical axes.
sm.regui.metaGenerator.defineType(sm.regui.UDim2, {
    name = "ReGui.UDim2",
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
                { "xScale?",  "number" },
                { "xOffset?", "number" },
                { "yScale?",  "number" },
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
        --- Returns the resolved horizontal and vertical size in pixels.
        {
            name = "resolve",
            overloads = { { { "screenSize", "ReGui.Vector2" } } },
            parameters = { { "screenWidth", "number" }, { "screenHeight", "number" } },
            returnType = "number, number"
        }
    }
})
