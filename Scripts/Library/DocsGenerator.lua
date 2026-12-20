--- Reads the descriptions out of the doc comments of the Lua files, and writes them to the JSON file that `sm.regui.docs` reads. Needs the editor.
--
-- A block of `---` lines above a definition describes it:
--   defineInstanceClass("Type"          the type
--   :defineProperty/Field/Method("name" a member of the class that was defined last
--   defineType( ... name = "Type"       the type; a `{` above `name = "member"` in its lists is a member
--   a `{ "name", ...` row of `fields`   a member
--   defineFunction(tbl, { / defineBaseFunction({ / defineBaseProperty({   a member of the type that `defineType(tbl, ...)` named in the same file, `ReGui`
--                                                                         for `sm.regui`, / of `ReGui.Instance`
--   createClassEntry( / createAliasEntry( / createPropertyClass(               a type of the editor
-- `---@arg name Text` describes a parameter, `---@setter Text` the setter of a base property. `---@property name Text` describes a property of the
-- class that was defined last, so a class can list its properties in one block above `onInit`. A line that does not start with `@` continues the text before it.
-- `---@owner Type` and `---@member name` say what a block describes when no definition follows. A block above anything else is a normal comment and is ignored.
--
-- The structure of a class is checked, and `generate` fails with every problem it found instead of writing the file:
--   every `defineProperty` of a class needs a description, either `---@property` in the block above `onInit` or a comment above the line;
--   every `---@property` must name a property that the class defines, and the block lists them in the order they are defined.

-- The paths name sm.regui by its id: `generate` can be called by the script of an addon, where `$CONTENT_DATA` is the addon.
local CONTENT = resolveContentData("$CONTENT_DATA")

local DEFAULT_OUTPUT = CONTENT .. "/ReGui/Language/English/Descriptions.json"

local LIBRARY_SOURCES = {
    CONTENT .. "/Scripts/Library/InstanceManager.lua",
    CONTENT .. "/Scripts/Library/MetaGenerator.lua",
    CONTENT .. "/Scripts/Library/Meta.lua",
    CONTENT .. "/Scripts/Library/GuiUtilities.lua",
    CONTENT .. "/Scripts/Library/LayoutLoader.lua",
    CONTENT .. "/Scripts/Library/VideoPlayer.lua",
    CONTENT .. "/Scripts/Library/ReGuiInterface.lua",
    CONTENT .. "/Scripts/Meta/InstanceMeta.lua",
    CONTENT .. "/Scripts/Meta/EditorMeta.lua"
}

local function getDefaultSources()
    local sources = sm.regui.widgetDatabase.getSourceFiles(CONTENT)
    for _, path in ipairs(LIBRARY_SOURCES) do
        sources[#sources + 1] = path
    end

    return sources
end

local function splitLines(text)
    local lines = {}
    for line in (text:gsub("\r\n?", "\n") .. "\n"):gmatch("(.-)\n") do
        lines[#lines + 1] = line
    end

    return lines
end

--- Joins lines into a text without the empty lines around it. Nil when nothing is left.
local function joinLines(lines)
    local copy = {}
    for index, line in ipairs(lines) do
        copy[index] = line:gsub("%s+$", "")
    end

    while copy[1] == "" do
        table.remove(copy, 1)
    end

    while copy[#copy] == "" do
        table.remove(copy)
    end

    return #copy > 0 and table.concat(copy, "\n") or nil
end

local function parseBlock(texts)
    local block = { description = {}, parameters = {}, properties = {} }
    local current = block.description

    for _, text in ipairs(texts) do
        local tag, rest = text:match("^@(%S+)%s*(.-)%s*$")
        if tag == "arg" or tag == "property" then
            local name, description = rest:match("^(%S+)%s*(.*)$")
            current = { description or "" }

            local list = tag == "arg" and block.parameters or block.properties
            list[#list + 1] = { name = name, lines = current, indented = true }
        elseif tag == "setter" then
            current = { rest }
            block.setter = current
        elseif tag == "owner" then
            block.owner = rest
            current = {}
        elseif tag == "member" then
            block.member = rest
            current = {}
        elseif tag then
            current = {}
        else
            current[#current + 1] = text
        end
    end

    -- The lines that continue a parameter or a property are indented under it: that is not part of the text.
    for _, list in ipairs({ block.parameters, block.properties }) do
        for _, item in ipairs(list) do
            for index = 2, #item.lines do
                item.lines[index] = item.lines[index]:gsub("^%s+", "")
            end
        end
    end

    return block
end

local function nextName(lines, index)
    return lines[index + 1] and lines[index + 1]:match('^%s*name = "([^"]+)"')
end

local function nextString(lines, index)
    return lines[index + 1] and lines[index + 1]:match('^%s*"([^"]+)"')
end

--- What the line right after a block is a definition of: `{ owner, member?, base? }`, or nil.
local function resolveTarget(lines, index, t, state)
    local className = t:match('defineInstanceClass%("([^"]+)"')
    if className and t:sub(1, 8) ~= "function" then
        return { owner = className }
    end

    local memberName = t:match(':define[PFM]%a+%("([^"]+)"')
    if memberName then
        return { owner = state.classOwner, member = memberName }
    end

    if t:find("^sm%.regui%.meta%a*%.defineType%(") then
        local name = nextName(lines, index)
        return name and { owner = name }
    end

    if t == "createClassEntry(" or t == "createAliasEntry(" then
        local name = nextString(lines, index)
        return name and { owner = name }
    end

    if t == "createPropertyClass(" then
        local name = nextString(lines, index)
        return name and { owner = "ReGuiEditor.Property." .. name }
    end

    local functionTable = t:match("^sm%.regui%.meta%a*%.defineFunction%(([^,]+), {$")
    if functionTable then
        local name = nextName(lines, index)
        local owner = functionTable == "sm.regui" and "ReGui" or state.typeByTable[functionTable]
        if name and owner == nil then
            error("ReGui docs: the comment above line " .. (index + 1) .. " describes a function of '" .. functionTable .. "', which has no defineType in the same file.", 0)
        end

        return name and { owner = owner, member = name }
    end

    if t == "defineBaseFunction({" or t == "defineBaseProperty({" then
        local name = nextName(lines, index)
        return name and { owner = "ReGui.Instance", member = name, base = t == "defineBaseProperty({" }
    end

    if t == "{" then
        local name = nextName(lines, index)
        return name and { owner = state.owner, member = name }
    end

    local row = t:match('^{ "([^"]+)"')
    if row and state.context ~= "parameters" then
        return { owner = state.owner, member = row }
    end

    return nil
end

--- Keeps track of what the code around a line defines.
local function updateState(lines, index, t, indent, state)
    local className = t:match('defineInstanceClass%("([^"]+)"')
    if className and t:sub(1, 8) ~= "function" then
        state.owner, state.classOwner = className, className
    end

    if state.context and indent == state.contextIndent and t:sub(1, 1) == "}" then
        state.context = nil
    end

    local typeTable = t:match("^sm%.regui%.meta%a*%.defineType%(([^,]+), {$")
    if t:find("^sm%.regui%.meta%a*%.defineType%(") then
        state.awaitTypeName, state.typeTable = true, typeTable
    elseif state.awaitTypeName then
        local name = t:match('^name = "([^"]+)"')
        if name then
            state.owner, state.awaitTypeName, state.context = name, false, nil
            if state.typeTable then
                state.typeByTable[state.typeTable] = name
            end
        end
    end

    if t == "createClassEntry(" or t == "createAliasEntry(" then
        state.owner, state.context, state.contextIndent = nextString(lines, index), "fields", -1
    elseif t == "createPropertyClass(" then
        state.owner, state.context, state.contextIndent = "ReGuiEditor.Property." .. nextString(lines, index), "fields", -1
    elseif t:match("^sm%.regui%.meta%a*%.defineFunction%(([^,]+), {$") then
        local functionTable = t:match("^sm%.regui%.meta%a*%.defineFunction%(([^,]+), {$")
        state.owner = functionTable == "sm.regui" and "ReGui" or state.typeByTable[functionTable]
    elseif t == "defineBaseFunction({" or t == "defineBaseProperty({" then
        state.owner, state.context = "ReGui.Instance", nil
    elseif t == "fields = {" then
        state.context, state.contextIndent = "fields", indent
    elseif t == "parameters = {" then
        state.context, state.contextIndent = "parameters", indent
    elseif t == "functions = {" then
        state.context = nil
    elseif t:find("^local INSTANCE_FIELD_META = {") then
        state.owner, state.context, state.contextIndent = "ReGui.Instance", "fields", 0
    end
end

local function describe(tree, where, owner, member, text, parameters)
    local entry = tree[owner]
    if entry == nil then
        entry = { members = {} }
        tree[owner] = entry
    end

    local key = owner .. (member and "." .. member or "")
    if member == nil then
        if entry.description then
            error("ReGui docs: '" .. key .. "' is described twice, at " .. where .. ".", 0)
        end

        entry.description = text
        return
    end

    local target = entry.members[member]
    if target and (target.description or next(target.parameters)) then
        error("ReGui docs: '" .. key .. "' is described twice, at " .. where .. ".", 0)
    end

    entry.members[member] = { description = text, parameters = parameters }
end

--- Compares what a class defines with what it describes. Adds a text to `problems` for everything that does not follow the structure.
local function checkStructure(path, state, problems)
    local definedNames = {}
    for _, definition in ipairs(state.defined) do
        local owner = definedNames[definition.owner]
        if owner == nil then
            owner = {}
            definedNames[definition.owner] = owner
        end

        owner[definition.name] = true
        owner[#owner + 1] = definition.name

        if not state.documented[definition.owner .. "." .. definition.name] then
            problems[#problems + 1] = path .. ":" .. definition.line .. ": the property '" .. definition.name .. "' of " .. definition.owner .. " has no description."
        end
    end

    for owner, listed in pairs(state.listed) do
        local defined = definedNames[owner] or {}
        local expected = {}

        for _, item in ipairs(listed) do
            if defined[item.name] then
                expected[#expected + 1] = item.name
            else
                problems[#problems + 1] = path .. ":" .. item.line .. ": '" .. item.name .. "' is described as a property of " .. owner .. ", which does not define it."
            end
        end

        local order = {}
        for _, name in ipairs(defined) do
            for _, item in ipairs(listed) do
                if item.name == name then
                    order[#order + 1] = name
                    break
                end
            end
        end

        if table.concat(order, ",") ~= table.concat(expected, ",") then
            problems[#problems + 1] = path .. ":" .. listed[1].line .. ": the properties of " .. owner .. " are not listed in the order they are defined: " .. table.concat(order, ", ") .. "."
        end
    end
end

local function readSource(tree, path, problems)
    local lines = splitLines(reguieditor.fs.readText(path))
    local state = { defined = {}, documented = {}, listed = {}, typeByTable = {} }
    local pending = {}

    for index, line in ipairs(lines) do
        local t = line:match("^%s*(.-)%s*$")
        if t:sub(1, 3) == "---" and t:sub(1, 4) ~= "----" then
            pending[#pending + 1] = (t:sub(4):gsub("^ ", ""))
        else
            if #pending > 0 then
                local block = parseBlock(pending)
                pending = {}

                for _, property in ipairs(block.properties) do
                    local owner = block.owner or state.classOwner
                    if owner == nil then
                        error("ReGui docs: the property '" .. property.name .. "' at " .. path .. ":" .. index .. " is not inside a class that was defined.", 0)
                    end

                    describe(tree, path .. ":" .. index, owner, property.name, joinLines(property.lines), {})
                    state.documented[owner .. "." .. property.name] = true

                    if block.owner == nil then
                        local listed = state.listed[owner]
                        if listed == nil then
                            listed = {}
                            state.listed[owner] = listed
                        end

                        listed[#listed + 1] = { name = property.name, line = index }
                    end
                end

                local target
                if block.owner then
                    target = { owner = block.owner, member = block.member }
                elseif t ~= "" then
                    target = resolveTarget(lines, index, t, state)
                end

                if target and target.owner == nil then
                    error("ReGui docs: the comment above " .. path .. ":" .. index .. " is not inside a class that was defined.", 0)
                end

                if target then
                    local where = path .. ":" .. index
                    local parameters = {}
                    for _, parameter in ipairs(block.parameters) do
                        parameters[parameter.name] = joinLines(parameter.lines)
                    end

                    local text = joinLines(block.description)
                    if text or next(parameters) then
                        describe(tree, where, target.owner, target.member, text, parameters)
                        if target.member then
                            state.documented[target.owner .. "." .. target.member] = true
                        end
                    end

                    local setter = block.setter and joinLines(block.setter)
                    if setter and target.member then
                        local setterName = "set" .. target.member:sub(1, 1):upper() .. target.member:sub(2)
                        describe(tree, where, target.owner, setterName, setter, {})
                    end
                end
            end

            if t ~= "" then
                updateState(lines, index, t, #line:match("^[ \t]*"), state)

                local propertyName = t:match(':defineProperty%("([^"]+)"')
                if propertyName and state.classOwner and t:sub(1, 8) ~= "function" then
                    state.defined[#state.defined + 1] = { owner = state.classOwner, name = propertyName, line = index }
                end
            end
        end
    end

    checkStructure(path, state, problems)
end

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function quote(text)
    return '"' .. text:gsub('[%c"\\]', function(character)
        return ESCAPES[character] or string.format("\\u%04x", character:byte())
    end) .. '"'
end

local function getSortedKeys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        keys[#keys + 1] = key
    end

    table.sort(keys)
    return keys
end

--- Writes the tree as JSON with sorted keys, so that a regenerated file only differs where a description did.
local function encode(tree)
    local lines = { "{" }
    local owners = getSortedKeys(tree)

    for ownerIndex, owner in ipairs(owners) do
        local entry = tree[owner]
        local parts = {}

        if entry.description then
            parts[#parts + 1] = "\t\t\"description\": " .. quote(entry.description)
        end

        local names = getSortedKeys(entry.members)
        if #names > 0 then
            local members = {}
            for _, name in ipairs(names) do
                local member = entry.members[name]
                if next(member.parameters) == nil then
                    members[#members + 1] = "\t\t\t" .. quote(name) .. ": " .. quote(member.description)
                else
                    local fields = {}
                    if member.description then
                        fields[#fields + 1] = "\t\t\t\t\"description\": " .. quote(member.description)
                    end

                    local parameters = {}
                    for _, parameter in ipairs(getSortedKeys(member.parameters)) do
                        parameters[#parameters + 1] = "\t\t\t\t\t" .. quote(parameter) .. ": " .. quote(member.parameters[parameter])
                    end

                    fields[#fields + 1] = "\t\t\t\t\"parameters\": {\n" .. table.concat(parameters, ",\n") .. "\n\t\t\t\t}"
                    members[#members + 1] = "\t\t\t" .. quote(name) .. ": {\n" .. table.concat(fields, ",\n") .. "\n\t\t\t}"
                end
            end

            parts[#parts + 1] = "\t\t\"members\": {\n" .. table.concat(members, ",\n") .. "\n\t\t}"
        end

        lines[#lines + 1] = "\t" .. quote(owner) .. ": {\n" .. table.concat(parts, ",\n") .. "\n\t}" .. (ownerIndex < #owners and "," or "")
    end

    lines[#lines + 1] = "}"
    return table.concat(lines, "\n") .. "\n"
end

function sm.regui.docs.generate(sources, output)
    if reguieditor == nil then
        error("sm.regui.docs.generate needs the editor.", 2)
    end

    local tree, problems = {}, {}
    for _, path in ipairs(sources or getDefaultSources()) do
        readSource(tree, path, problems)
    end

    if #problems > 0 then
        error("ReGui docs: the code does not follow the structure:\n" .. table.concat(problems, "\n"), 0)
    end

    reguieditor.fs.writeText(output or DEFAULT_OUTPUT, encode(tree))
    sm.regui.metaGenerator.reloadDescriptions()
end
