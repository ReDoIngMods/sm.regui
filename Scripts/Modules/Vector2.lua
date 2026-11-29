local components = setmetatable({}, { __mode = "k" })

local Vector2 = {}

Vector2.__type = "Vector2"
Vector2.__typeid = 60003
Vector2.__metatable = "protected"

Vector2.__index = function(self, key)
    return components[self][key] or Vector2[key]
end
Vector2.__newindex = function(self, key, value)
    local values = components[self]
    if values and (key == "x" or key == "y") then
        values[key] = value
        return
    end

    error(string.format("Attempt to set invalid property '%s' on Vector2.", tostring(key)), 2)
end
Vector2.__tostring = function(self)
    return string.format("{<Vector2>, x = %s, y = %s}", tostring(self.x), tostring(self.y))
end

Arithmetic.define(Vector2, "x", "y")

Vector2.__unm = function(self)
    return Vector2.new(-self.x, -self.y)
end
Vector2.__eq = function(left, right)
    return type(left) == "Vector2" and type(right) == "Vector2" and left.x == right.x and left.y == right.y
end

function Vector2.new(x, y)
    if not x then x = 0 end
    if not y then y = 0 end

    local value = setmetatable({}, Vector2)
    components[value] = {
        x = x,
        y = y
    }

    return value
end

function Vector2:lerp(goal, alpha)
    return Vector2.new(
        self.x + (goal.x - self.x) * alpha,
        self.y + (goal.y - self.y) * alpha
    )
end

MetaGenerator.defineType(Vector2, {
    name = "ReGui.Vector2",
    description = "A pair of numbers for 2D values, such as an anchor point.",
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

sm.regui.Vector2 = Vector2
