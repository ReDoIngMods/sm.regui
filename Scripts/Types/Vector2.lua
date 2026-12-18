local components = setmetatable({}, { __mode = "k" })

local Vector2 = {}
Vector2.__type = "Vector2"
Vector2.__typeid = 60003
Vector2.__metatable = "protected"

function Vector2:__index(key)
    return components[self][key] or Vector2[key]
end

function Vector2:__newindex(key, value)
    local values = components[self]
    if values and (key == "x" or key == "y") then
        values[key] = value
        return
    end

    error(string.format("Attempt to set invalid property '%s' on Vector2.", tostring(key)), 2)
end

function Vector2:__tostring()
    return string.format("{<Vector2>, x = %s, y = %s}", tostring(self.x), tostring(self.y))
end

function Vector2:__unm()
    return Vector2.new(-self.x, -self.y)
end

function Vector2:__eq(other)
    return type(other) == "Vector2" and self.x == other.x and self.y == other.y
end

sm.regui.arithmetic.defineArithmeticMetamethods(Vector2, "x", "y")

---@param x number? Defaults to 0.
---@param y number? Defaults to 0.
---@return ReGui.Vector2
function Vector2.new(x, y)
    local value = setmetatable({}, Vector2)
    components[value] = {
        x = x or 0,
        y = y or 0
    }

    return value
end

---@param goal ReGui.Vector2
---@param alpha number
---@return ReGui.Vector2
function Vector2:lerp(goal, alpha)
    return Vector2.new(
        self.x + (goal.x - self.x) * alpha,
        self.y + (goal.y - self.y) * alpha
    )
end

sm.regui.Vector2 = Vector2

--- A pair of numbers for 2D values, such as an anchor point.
sm.regui.metaGenerator.defineType(sm.regui.Vector2, {
    name = "ReGui.Vector2",
    fields = {
        { "x", "number" },
        { "y", "number" }
    },
    functions = {
        {
            name = "new",
            static = true,
            parameters = { { "x?", "number" }, { "y?", "number" } },
            returnType = "ReGui.Vector2"
        },
        {
            name = "lerp",
            parameters = { { "goal", "ReGui.Vector2" }, { "alpha", "number" } },
            returnType = "ReGui.Vector2"
        }
    }
})
