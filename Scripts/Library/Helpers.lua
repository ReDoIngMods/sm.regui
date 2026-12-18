---@param source table
---@param destination table
---@diagnostic disable-next-line: lowercase-global
function copyTableData(source, destination)
    for key, value in pairs(source) do
        destination[key] = value
    end
end

---@generic T
---@param value T
---@return T
---@diagnostic disable-next-line: lowercase-global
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

--- Makes a `$CONTENT_DATA` path explicit: the id of the mod that runs the code right now takes its place. `$CONTENT_DATA` is the mod whose script is running,
--- so a path that is kept and read later, while another mod's script runs, would point at the wrong mod.
---@param path string
---@return string
---@diagnostic disable-next-line: lowercase-global
function resolveContentData(path)
    if path:sub(1, 13) ~= "$CONTENT_DATA" then
        return path
    end

    return "$CONTENT_" .. getRunningModId() .. path:sub(14)
end

--- The id of the mod that runs the code right now, as text. Not the mod whose file the code is in: the code of sm.regui that an addon calls
--- runs as the addon.
---@return string
---@diagnostic disable-next-line: lowercase-global
function getRunningModId()
    return sm.json.open("$CONTENT_DATA/description.json", true).localId
end
