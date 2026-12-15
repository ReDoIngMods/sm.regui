---@param source table
---@param destination table
function copyTableData(source, destination)
    for key, value in pairs(source) do
        destination[key] = value
    end
end

---@generic T
---@param value T
---@return T
function deepCopy(value)
    if rawtype(value) ~= "table" then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = deepCopy(child)
    end

    return copy
end
