sm.regui.docs = {}

-- The description files, in the order they were added. Each is a JSON file with the descriptions by type name, made by `sm.regui.docs.generate`
-- from the doc comments of the Lua files. Every file is read when something first asks for a description.
local files = {}

local sourcesByOwner = nil
local missingByOwner = {}
local missingOwners = {}
local seenMissing = {}

--- Removes the empty lines around a text and the indentation that all its lines share, so a text can be indented like the code around it.
local function readText(value, where)
    if type(value) ~= "string" then
        error("ReGui docs: " .. where .. " must be a string.", 0)
    end

    local lines = {}
    for line in (value:gsub("\r\n?", "\n") .. "\n"):gmatch("(.-)\n") do
        lines[#lines + 1] = line:gsub("%s+$", "")
    end

    while lines[1] == "" do
        table.remove(lines, 1)
    end

    while lines[#lines] == "" do
        table.remove(lines)
    end

    if #lines == 0 then
        error("ReGui docs: " .. where .. " must not be empty.", 0)
    end

    local indent = math.huge
    for _, line in ipairs(lines) do
        if line ~= "" then
            indent = math.min(indent, #line:match("^[ \t]*"))
        end
    end

    for index, line in ipairs(lines) do
        lines[index] = line:sub(indent + 1)
    end

    return table.concat(lines, "\n")
end

local function readMember(value, where)
    if type(value) == "string" then
        return { text = readText(value, where), parameters = {} }
    end

    if type(value) ~= "table" then
        error("ReGui docs: " .. where .. " must be a string, or a table with 'description' and 'parameters'.", 0)
    end

    local member = { parameters = {} }
    for key, child in pairs(value) do
        if key == "description" then
            member.text = readText(child, where)
        elseif key == "parameters" and type(child) == "table" then
            for name, parameter in pairs(child) do
                member.parameters[name] = readText(parameter, where .. " parameter '" .. tostring(name) .. "'")
            end
        else
            error("ReGui docs: " .. where .. " has the unknown entry '" .. tostring(key) .. "'. Use 'description' and 'parameters'.", 0)
        end
    end

    return member
end

local function readSource(path, owner, value)
    local where = "'" .. tostring(owner) .. "' in " .. path
    if type(value) ~= "table" then
        error("ReGui docs: " .. where .. " must be a table with 'description' and 'members'.", 0)
    end

    local source = { path = path, members = {}, used = {} }
    for key, child in pairs(value) do
        if key == "description" then
            source.text = readText(child, where)
        elseif key == "members" and type(child) == "table" then
            for name, member in pairs(child) do
                source.members[name] = readMember(member, "'" .. tostring(owner) .. "." .. tostring(name) .. "' in " .. path)
            end
        else
            error("ReGui docs: " .. where .. " has the unknown entry '" .. tostring(key) .. "'. Use 'description' and 'members'.", 0)
        end
    end

    return source
end

local function getSources(owner)
    if sourcesByOwner == nil then
        sourcesByOwner = {}

        for _, file in ipairs(files) do
            local path = file.path
            if not sm.json.fileExists(path) then
                error("ReGui docs: " .. path .. " does not exist. Run sm.regui.docs.generate() in the editor to make it.", 0)
            end

            for name, value in pairs(sm.json.open(path, true)) do
                sourcesByOwner[name] = sourcesByOwner[name] or {}
                table.insert(sourcesByOwner[name], readSource(path, name, value))
            end
        end
    end

    return sourcesByOwner[owner] or {}
end

--- Returns the text, and marks it as used. The key of a text is the member, then the member and the parameter, and "" for the type.
local function find(owner, member, parameter)
    for _, source in ipairs(getSources(owner)) do
        local text, key
        if member == nil then
            text, key = source.text, ""
        else
            local entry = source.members[member]
            if entry ~= nil then
                if parameter == nil then
                    text, key = entry.text, member
                else
                    text, key = entry.parameters[parameter], member .. "." .. parameter
                end
            end
        end

        if text ~= nil then
            source.used[key] = true
            return text
        end
    end

    return nil
end

local function recordMissing(owner, member, parameter)
    local name = "(type)"
    if member ~= nil then
        name = parameter ~= nil and member .. "." .. parameter or member
    end

    local seenKey = owner .. "|" .. name
    if seenMissing[seenKey] then
        return
    end

    seenMissing[seenKey] = true

    if missingByOwner[owner] == nil then
        missingByOwner[owner] = {}
        missingOwners[#missingOwners + 1] = owner
    end

    table.insert(missingByOwner[owner], name)
end

--- Makes the next lookup read the files again.
function sm.regui.metaGenerator.reloadDescriptions()
    sourcesByOwner = nil
end

--- Forgets the description files that a mod added.
---@param modId string
function sm.regui.metaGenerator.removeDescriptions(modId)
    for index = #files, 1, -1 do
        if files[index].modId == modId then
            table.remove(files, index)
        end
    end

    sourcesByOwner = nil
end

function sm.regui.docs.addFile(path)
    files[#files + 1] = { path = resolveContentData(path), modId = getRunningModId() }
    sourcesByOwner = nil
end

function sm.regui.docs.get(owner, member, parameter)
    local text = find(owner, member, parameter)
    if text == nil then
        recordMissing(owner, member, parameter)
    end

    return text
end

local function isEditorOwner(owner)
    return owner:find("^ReGuiEditor%.") ~= nil
end

--- Whether a member has a description. Unlike `get`, a missing one is not recorded: for members that are described only when they need more than their name says.
---@param owner string
---@param member string
---@return boolean
function sm.regui.metaGenerator.hasDescription(owner, member)
    return find(owner, member) ~= nil
end

--- Prints, for each type, the members that were asked for and have no description. Each is printed once.
---@param editor boolean Whether to report the types of the editor (`ReGuiEditor.*`), or the others.
function sm.regui.metaGenerator.reportMissingDescriptions(editor)
    local remaining = {}
    for _, owner in ipairs(missingOwners) do
        if isEditorOwner(owner) == editor then
            print("ReGui docs: " .. owner .. " has no description for: " .. table.concat(missingByOwner[owner], ", ") .. ".")
            missingByOwner[owner] = nil
        else
            remaining[#remaining + 1] = owner
        end
    end

    missingOwners = remaining
end

--- Prints the texts that nothing asked for, like those of a member that was renamed or of a type that does not exist.
---@param editor boolean Whether to check the types of the editor (`ReGuiEditor.*`), or the others.
function sm.regui.metaGenerator.reportUnusedDescriptions(editor)
    getSources("")
    ---@cast sourcesByOwner table

    local owners = {}
    for owner in pairs(sourcesByOwner) do
        if isEditorOwner(owner) == editor then
            owners[#owners + 1] = owner
        end
    end

    table.sort(owners)

    for _, owner in ipairs(owners) do
        for _, source in ipairs(sourcesByOwner[owner]) do
            local unused = {}
            if source.text and not source.used[""] then
                unused[#unused + 1] = owner
            end

            for name, member in pairs(source.members) do
                if member.text and not source.used[name] then
                    unused[#unused + 1] = owner .. "." .. name
                end

                for parameter in pairs(member.parameters) do
                    if not source.used[name .. "." .. parameter] then
                        unused[#unused + 1] = owner .. "." .. name .. "." .. parameter
                    end
                end
            end

            table.sort(unused)

            for _, key in ipairs(unused) do
                print("ReGui docs: '" .. key .. "' in " .. source.path .. " describes nothing.")
            end
        end
    end
end
