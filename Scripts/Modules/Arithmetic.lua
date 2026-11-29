Arithmetic = {}

local OPERATIONS = {
    __add = function(a, b) return a + b end,
    __sub = function(a, b) return a - b end,
    __mul = function(a, b) return a * b end,
    __div = function(a, b) return a / b end,
    __mod = function(a, b) return a % b end,
    __pow = function(a, b) return a ^ b end
}

---Defines the arithmetic metamethods of a type that has two components.
---Each operand is the type or a number, and a number is used for both components.
---@param tbl table The type, with `__type` and `new` defined.
---@param first string The name of the first component.
---@param second string The name of the second component.
function Arithmetic.define(tbl, first, second)
    local typeName = tbl.__type

    local function getComponents(value)
        if type(value) == typeName then
            return value[first], value[second]
        end

        return value, value
    end

    for metamethod, operation in pairs(OPERATIONS) do
        tbl[metamethod] = function(left, right)
            local leftFirst, leftSecond = getComponents(left)
            local rightFirst, rightSecond = getComponents(right)

            return tbl.new(operation(leftFirst, rightFirst), operation(leftSecond, rightSecond))
        end
    end
end
