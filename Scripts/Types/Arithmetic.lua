sm.regui.arithmetic = {}

local operations = {
    __add = function(left, right) return left + right end,
    __sub = function(left, right) return left - right end,
    __mul = function(left, right) return left * right end,
    __div = function(left, right) return left / right end,
    __mod = function(left, right) return left % right end,
    __pow = function(left, right) return left ^ right end
}

---Defines the arithmetic metamethods of a type that has two components.
---Each operand is the type or a number, and a number is used for both components.
---@param typeTable table The type, with `__type` and `new` defined.
---@param firstComponent string The name of the first component.
---@param secondComponent string The name of the second component.
function sm.regui.arithmetic.defineArithmeticMetamethods(typeTable, firstComponent, secondComponent)
    local function getOperandComponents(operand)
        if type(operand) == typeTable.__type then
            return operand[firstComponent], operand[secondComponent]
        end

        return operand, operand
    end

    for metamethod, operation in pairs(operations) do
        typeTable[metamethod] = function(left, right)
            local leftFirst, leftSecond = getOperandComponents(left)
            local rightFirst, rightSecond = getOperandComponents(right)

            return typeTable.new(operation(leftFirst, rightFirst), operation(leftSecond, rightSecond))
        end
    end
end
