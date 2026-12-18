sm.regui.widgetDatabase = {}

-- What ReGui itself calls to load a database. Not part of the API, so it is not in the meta.
sm.regui.widgetLoader = {}

local DATABASE_PATH = "/ReGui/Widgets/Database/widgets.widgetdb"
local DESCRIPTIONS_PATH = "/ReGui/Language/English/Descriptions.json"

-- What each mod has loaded of its database, by mod id: `types` and `widgets`. A mod loads its database once, however many scripts ask for it.
local loaded = {}

--- A path in a database file is relative to the mod that has the file: `$CONTENT_DATA` stands for that mod.
local function resolve(content, path)
    return (path:gsub("^%$CONTENT_DATA", function() return content end))
end

local function readJson(path, what)
    local ok, result = pcall(sm.json.open, path, true)
    if not ok or type(result) ~= "table" then
        error("The " .. what .. " '" .. path .. "' could not be read: " .. tostring(result), 3)
    end

    return result
end

local function readList(file, list, field, content)
    local paths = {}
    if list == nil then
        return paths
    end

    if type(list) ~= "table" then
        error("The '" .. field .. "' of '" .. file .. "' has to be a list of paths.", 3)
    end

    for index, path in ipairs(list) do
        if type(path) ~= "string" then
            error("Entry " .. index .. " of the '" .. field .. "' of '" .. file .. "' has to be a path.", 3)
        end

        paths[index] = resolve(content, path)
    end

    return paths
end

--- Reads the database of a mod: `{ sets: { name: string, types: string[], widgets: string[] }[] }`, with every path made explicit for `content`.
--- Nil when the mod has no database.
---@param content string The mod, as `$CONTENT_DATA` or `$CONTENT_<id>`.
local function read(content)
    local path = content .. DATABASE_PATH
    if not sm.json.fileExists(path) then
        return nil
    end

    local database = readJson(path, "widget database")
    local result = { sets = {} }

    for _, setPath in ipairs(readList(path, database.widgetSetList, "widgetSetList", content)) do
        local set = readJson(setPath, "widget set")
        if type(set.name) ~= "string" or set.name == "" then
            error("The widget set '" .. setPath .. "' needs a 'name'.", 2)
        end

        result.sets[#result.sets + 1] = {
            name = set.name,
            types = readList(setPath, set.typeList, "typeList", content),
            widgets = readList(setPath, set.widgetList, "widgetList", content)
        }
    end

    return result
end

--- Every Lua file a mod lists, types first, and the file its descriptions are written to and read from: `ReGui/Language/English/Descriptions.json`.
---@param content string The mod, as `$CONTENT_DATA` or `$CONTENT_<id>`.
---@return string[] sources
---@return string descriptions
function sm.regui.widgetDatabase.getSourceFiles(content)
    local database = read(content)
    local sources = {}
    local descriptions = content .. DESCRIPTIONS_PATH
    if not database then
        return sources, descriptions
    end

    for _, set in ipairs(database.sets) do
        for _, path in ipairs(set.types) do
            sources[#sources + 1] = path
        end
    end

    for _, set in ipairs(database.sets) do
        for _, path in ipairs(set.widgets) do
            sources[#sources + 1] = path
        end
    end

    return sources, descriptions
end

local function getLoaded()
    local modId = getRunningModId()
    loaded[modId] = loaded[modId] or {}

    return loaded[modId]
end

-- Loads the types of the running mod. ReGui loads them before the rest of its library.
function sm.regui.widgetLoader.loadTypes()
    local state = getLoaded()
    if state.types then
        return
    end

    state.types = true

    local database = read("$CONTENT_DATA")
    if not database then
        return
    end

    for _, set in ipairs(database.sets) do
        for _, path in ipairs(set.types) do
            dofile(path)

            print("Loaded module: " .. path)
        end
    end
end

-- Loads the widgets of the running mod, and its descriptions when it has `ReGui/Language/English/Descriptions.json`. A class that a set defines and that sets no category of its own is listed under the name of the set.
function sm.regui.widgetLoader.loadWidgets()
    local state = getLoaded()
    if state.widgets then
        return
    end

    state.widgets = true

    local database = read("$CONTENT_DATA")
    if database then
        local classes = sm.regui.instanceManager.instanceClasses
        for _, set in ipairs(database.sets) do
            local before = {}
            for typeName in pairs(classes) do
                before[typeName] = true
            end

            for _, path in ipairs(set.widgets) do
                dofile(path)
            end

            for typeName, instanceClass in pairs(classes) do
                if not before[typeName] and instanceClass:getCategory() == nil then
                    instanceClass:setCategory(set.name)
                end
            end
        end
    end

    if sm.json.fileExists("$CONTENT_DATA" .. DESCRIPTIONS_PATH) then
        sm.regui.docs.addFile("$CONTENT_DATA" .. DESCRIPTIONS_PATH)
    end
end

--- Forgets that a mod loaded its database, so it can be loaded again after the mod was unloaded.
---@param modId string
function sm.regui.widgetLoader.forget(modId)
    loaded[modId] = nil
end

function sm.regui.loadWidgetDatabase()
    sm.regui.widgetLoader.loadTypes()
    sm.regui.widgetLoader.loadWidgets()
end
