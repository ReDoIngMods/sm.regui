--- Plays the `.revideo` folders that the video converter of the ReGui editor makes. `ReGui.VideoWidget` shows them; this file keeps the clock.
---@class ReGui
---@field video table
sm.regui.video = sm.regui.video or {}

--- Results of the in-game measurements that decide how videos are played.
sm.regui.video.constants = {
    -- Whether the game reads `ImageTile` and `ImageIndex` (a sheet of frames in one file). When false, videos have to be converted with one file per frame.
    tileSupported = true,
    -- How a path to the video's mod is written: `$CONTENT_<id>/...` (works from any mod) or `$CONTENT_DATA/...` (only the mod that runs the script).
    contentPathForm = "CONTENT_ID",
    -- The `Alpha` of the 1x1 widgets that make the game decode the next sheet early.
    preloadAlpha = 0,
    -- Whether decoding a sheet early removes the hitch of showing it.
    preloadUseful = true,
    -- "window": only the sheets around the playhead are referenced; "resident": every sheet that was shown stays loaded.
    defaultMemoryMode = "window",
    -- Seconds of video ahead of the playhead whose sheets are requested early. The game needs about 0.5 to 0.9 s to bring a sheet in when a 30 fps video asks for 8 or 9 a second.
    defaultPreloadTime = 2,
    -- In the editor, threads get sheets ready before the 1x1 widgets ask for them. Seconds beyond `preloadTime` up to which the pixels are held in memory
    -- (a sheet is about 15 MB; the editor keeps at most 20), and up to which they are decoded into the editor's texture cache.
    keepExtraTime = 1,
    warmExtraTime = 4,
    -- Most sheets the widget asks the editor to get ready each time it is drawn.
    warmCallsPerRender = 6,
    -- Most sheets requested early at once, whatever the time: each is a texture of the size of the sheet.
    maxPreloadSheets = 24,
    -- Sheets requested early at least, even when `preloadTime` is shorter than that: a big sheet takes the game longer to bring in, and covers fewer seconds.
    minPreloadSheets = 8,
    -- Seconds the picture waits, once the first sheets are asked for, when a video starts playing, and after a jump (the sound waits with it). 0 plays at once.
    startHold = 1,
    jumpHold = 0.5
}

--- The widgets that are playing or paused, by instance. A destroyed widget is dropped when it is next seen.
sm.regui.video.players = setmetatable({}, { __mode = "k" })

local manifests = {}

--- Reads the `video.json` of a video folder (already resolved to a `$CONTENT_<id>` path). The result is shared by every widget that shows the folder.
---@param folder string
---@return table? manifest Nil, with a message in the log, when there is no usable video.json.
function sm.regui.video.load(folder)
    local cached = manifests[folder]
    if cached ~= nil then
        return cached or nil
    end

    local opened, data = pcall(sm.json.open, folder .. "/video.json")
    if not opened or type(data) ~= "table" or type(data.timeline) ~= "table" or type(data.sheets) ~= "table" or #data.timeline == 0 then
        print("[ReGui] Could not read the video '" .. folder .. "': " .. tostring(opened and "video.json is not a video manifest" or data))
        manifests[folder] = false

        return nil
    end

    local starts = {}
    local tick = 0
    for index, entry in ipairs(data.timeline) do
        starts[index] = tick
        tick = tick + entry[2]
    end

    for index, sheet in ipairs(data.sheets) do
        sheet.index = index
    end

    -- Videos converted before P-frames have no `frames`: every picture is an I-frame, numbered over the sheets in order.
    if type(data.frames) ~= "table" then
        local frames = {}
        for index, sheet in ipairs(data.sheets) do
            for tile = 0, sheet.count - 1 do
                frames[sheet.first + tile + 1] = { index - 1, tile }
            end
        end

        data.frames = frames
    end

    if data.version == 2 then
        for _, frame in ipairs(data.frames) do
            if frame[3] and frame[3] >= 0 then
                print("[ReGui] The video '" .. folder .. "' was converted with an older converter that the library no longer plays. Convert it again.")
                return nil
            end
        end
    end

    local block = data.block or 0
    if block > 0 then
        data.cellsX = math.ceil(data.width / block)
        data.cellCount = data.cellsX * math.ceil(data.height / block)
    end

    data.starts = starts
    data.totalTicks = tick
    data.folder = folder
    manifests[folder] = data

    return data
end

--- Forgets what was read, so the next load reads the files again. Use it after converting a video again.
function sm.regui.video.clearCache()
    manifests = {}
end

--- The entry of the timeline that is on screen at a tick.
---@param manifest table
---@param tick integer Counted from 0.
---@return integer entry Counted from 1.
function sm.regui.video.findEntry(manifest, tick)
    local starts = manifest.starts
    local low = 1
    local high = #starts
    while low < high do
        local middle = math.floor((low + high + 1) / 2)
        if starts[middle] <= tick then
            low = middle
        else
            high = middle - 1
        end
    end

    return low
end

--- Where a picture of the video is: the sheet that holds it and its tile (counted from 0) in that sheet. A P-frame has no picture of its own: its sheet is nil.
---@param manifest table
---@param uniqueIndex integer Counted from 0.
---@return table? sheet
---@return integer tile
---@return table? frame The frame's entry: `[sheet, tile]` for an I-frame, `[-1, key, cell, sheet, tile, ...]` for a P-frame (`key` is the unique index of its I-frame).
function sm.regui.video.locate(manifest, uniqueIndex)
    local frame = manifest.frames[uniqueIndex + 1]
    if not frame then
        return nil, 0, nil
    end

    return manifest.sheets[frame[1] + 1], frame[2], frame
end

--- The rectangle of a tile of an I-frame sheet in pixels: x, y, width, height. The tiles are in a grid with a gutter around each.
---@param manifest table
---@param sheet table
---@param tile integer Counted from 0.
---@return integer x
---@return integer y
---@return integer width
---@return integer height
function sm.regui.video.tileRect(manifest, sheet, tile)
    local gutter = sheet.gutter or 0
    local column = tile % sheet.columns
    local row = math.floor(tile / sheet.columns)

    return column * (manifest.width + 2 * gutter) + gutter, row * (manifest.height + 2 * gutter) + gutter, manifest.width, manifest.height
end

--- Where a cell of a P-frame is: its rectangle in the sheet (x, y, width, height) and where it goes in the picture (x, y).
---@param manifest table
---@param sheet table A sheet of cells.
---@param tile integer Counted from 0.
---@param cell integer Counted from 0, row by row.
---@return integer x
---@return integer y
---@return integer width
---@return integer height
---@return integer pictureX
---@return integer pictureY
function sm.regui.video.cellRect(manifest, sheet, tile, cell)
    local block = manifest.block
    local pitch = block + 2 * sheet.gutter
    local pictureX = (cell % manifest.cellsX) * block
    local pictureY = math.floor(cell / manifest.cellsX) * block

    return (tile % sheet.columns) * pitch + sheet.gutter, math.floor(tile / sheet.columns) * pitch + sheet.gutter,
        math.min(block, manifest.width - pictureX), math.min(block, manifest.height - pictureY), pictureX, pictureY
end

--- What is on screen at a picture of the video, for a widget: the unique index of the I-frame under it, and for each cell that a P-frame has changed since then the sheet
--- and tile it shows (tables indexed by the cell, counted from 0). A widget that plays the video from frame to frame only applies the frames in between.
---@param widget table
---@param manifest table
---@param uniqueIndex integer Counted from 0.
---@return integer key
---@return table cellSheets
---@return table cellTiles
function sm.regui.video.cellsAt(widget, manifest, uniqueIndex)
    local frame = manifest.frames[uniqueIndex + 1]
    if frame[1] >= 0 then
        widget.videoKey = uniqueIndex
        widget.videoShown = uniqueIndex
        widget.videoCellSheets = {}
        widget.videoCellTiles = {}

        return uniqueIndex, widget.videoCellSheets, widget.videoCellTiles
    end

    local key = frame[2]
    local from = key + 1
    if widget.videoKey ~= key or not widget.videoShown or widget.videoShown > uniqueIndex or widget.videoShown < key then
        widget.videoCellSheets = {}
        widget.videoCellTiles = {}
    else
        from = widget.videoShown + 1
    end

    local sheets = widget.videoCellSheets
    local tiles = widget.videoCellTiles
    for index = from, uniqueIndex do
        local changed = manifest.frames[index + 1]
        for position = 3, #changed, 3 do
            sheets[changed[position]] = changed[position + 1]
            tiles[changed[position]] = changed[position + 2]
        end
    end

    widget.videoKey = key
    widget.videoShown = uniqueIndex

    return key, sheets, tiles
end

--- The sheets that show a picture of the video: one for an I-frame, the sheets of its cells (and the I-frame's) for a P-frame.
---@param manifest table
---@param uniqueIndex integer Counted from 0.
---@return table sheets
function sm.regui.video.sheetsOf(manifest, uniqueIndex)
    local frame = manifest.frames[uniqueIndex + 1]
    local result = {}
    if not frame then
        return result
    end

    if frame[1] >= 0 then
        result[1] = manifest.sheets[frame[1] + 1]
        return result
    end

    local seen = {}
    local key = manifest.frames[frame[2] + 1]
    result[1] = manifest.sheets[key[1] + 1]
    seen[key[1]] = true
    for position = 3, #frame, 3 do
        local sheetIndex = frame[position + 1]
        if not seen[sheetIndex] then
            seen[sheetIndex] = true
            result[#result + 1] = manifest.sheets[sheetIndex + 1]
        end
    end

    return result
end

-- The parameters the video converter gives the soundtrack (see Tools/Fmod/make_template.py in the editor): the volume is a factor from 0 to 2, the pitch
-- is in semitones from -24 to 24 (the sound plays faster and higher, or slower and lower).
local VOLUME_PARAMETER = "regui_volume"
local PITCH_PARAMETER = "regui_pitch"
local MIN_SEMITONES = -24
local MAX_SEMITONES = 24

-- Soundtracks that are being stopped: the ones that fade out and the ones that play out. Each one is a table of the effect, how, and how long it has been.
local stopping = {}

---@param manifest table?
---@return boolean hasControls Whether the soundtrack has the volume and pitch parameters (banks of videos converted before they existed have not).
local function hasControls(manifest)
    return manifest ~= nil and manifest.audio ~= nil and manifest.audio.controls == true
end

---@param ratio number
---@return number semitones
local function toSemitones(ratio)
    if ratio <= 0 then
        return MIN_SEMITONES
    end

    return math.max(MIN_SEMITONES, math.min(MAX_SEMITONES, 12 * math.log(ratio) / math.log(2)))
end

--- The volume and the pitch (in semitones) that the properties of a widget give its soundtrack. A video that is held (`speed` 0) is silent.
---@param widget ReGui.VideoWidget
---@return number volume
---@return number semitones
local function soundParameters(widget)
    local volume = widget.speed > 0 and math.max(0, math.min(widget.volume, 2)) or 0

    return volume, toSemitones(widget.speed * widget.pitch)
end

local function setVolume(effect, volume)
    pcall(effect.setParameter, effect, VOLUME_PARAMETER, volume)
end

local function setPitch(effect, semitones)
    pcall(effect.setParameter, effect, PITCH_PARAMETER, semitones)
end

local function destroyEffect(effect)
    pcall(effect.stopImmediate, effect)
    pcall(effect.destroy, effect)
end

--- Gives the soundtrack the volume, the speed and the pitch of the widget. The sound plays as fast as the video does, so a video at `speed` 2 has a sound that is
--- an octave higher. Only what changed is sent, unless `force`.
---@param widget ReGui.VideoWidget
---@param force boolean? Send everything, like for an effect that did not start yet.
function sm.regui.video.applySound(widget, force)
    local effect = widget.videoEffect
    if not effect or not hasControls(widget.videoManifest) then
        return
    end

    local volume, semitones = soundParameters(widget)
    if force or widget.videoVolumeApplied ~= volume then
        widget.videoVolumeApplied = volume
        setVolume(effect, volume)
    end

    if force or widget.videoPitchApplied ~= semitones then
        widget.videoPitchApplied = semitones
        setPitch(effect, semitones)
    end
end

--- The name that `sm.effect.createEffect2D` needs for the soundtrack of a video.
--- The game names the effects of a mod after the mod ("<mod id><effect name>") and, for a plain name, looks in the mod whose script is running.
--- A video of another mod than the script that plays it would not be found by its plain name, so the mod id of the video's folder goes in front.
---@param manifest table
---@return string
function sm.regui.video.effectName(manifest)
    local modId = tostring(manifest.folder):match("^%$CONTENT_(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)/")
    return (modId and modId:lower() or "") .. manifest.audio.effect
end

--- Starts the soundtrack of a video widget at a time. Does nothing when the video has none or the game cannot play it.
---@param widget ReGui.VideoWidget
---@param startTime number Seconds into the video.
function sm.regui.video.startSound(widget, startTime)
    local manifest = widget.videoManifest

    if not widget.sound or not manifest or not manifest.audio or manifest.audio.effect == nil or manifest.audio.effect == "" then
        sm.regui.video.stopSound(widget)
        return
    end

    if not (sm.effect and sm.effect.createEffect2D) then
        return
    end

    -- The effect is made once and started again for every loop and jump: making one loads the sound, starting one only plays it.
    local effect = widget.videoEffect
    local isNew = effect == nil
    if not effect then
        local created, result = pcall(sm.effect.createEffect2D, sm.regui.video.effectName(manifest))
        if not created or not result then
            return
        end

        effect = result
        widget.videoEffect = effect
    end

    -- The parameters are set before the effect starts, so that the sound starts with them and does not jump to them.
    sm.regui.video.applySound(widget, isNew)

    if not pcall(effect.start, effect, startTime) then
        pcall(effect.start, effect)
    end

    widget.videoSoundAge = 0
end

--- Stops the soundtrack of a video widget the way the widget's `cutOff` says, unless `cutOff` is given.
---   `immediate`  stops it at once.
---   `fade`       lowers its volume to nothing in `fadeTime` seconds.
---   `pitch`      lowers its pitch (and volume) like a record that slows down, in `fadeTime` seconds.
---   `finish`     lets it play to its end.
--- `fade` and `pitch` need a soundtrack from the converter that has the volume and pitch parameters; for older ones they stop it at once.
---@param widget ReGui.VideoWidget
---@param cutOff string?
function sm.regui.video.stopSound(widget, cutOff)
    local effect = widget.videoEffect
    if not effect then
        return
    end

    widget.videoEffect = nil
    cutOff = cutOff or widget.cutOff

    local duration = widget.fadeTime
    if (cutOff == "fade" or cutOff == "pitch") and (not hasControls(widget.videoManifest) or duration <= 0) then
        cutOff = "immediate"
    end

    if cutOff == "immediate" then
        destroyEffect(effect)
        return
    end

    local manifest = widget.videoManifest
    local volume, semitones = soundParameters(widget)
    stopping[#stopping + 1] = {
        effect = effect,
        cutOff = cutOff,
        elapsed = 0,
        duration = duration,
        volume = volume,
        semitones = semitones,
        -- A soundtrack that plays out is destroyed when it is done, or when it should long have been done (a safety for effects that never report it).
        limit = (manifest and manifest.audio and manifest.audio.duration or 0) / math.max(widget.speed * widget.pitch, 0.05) + 1
    }
end

--- Moves the soundtracks that are being stopped on, and destroys the ones that are done.
---@param deltaTime number
local function advanceStopping(deltaTime)
    for index = #stopping, 1, -1 do
        local item = stopping[index]
        local effect = item.effect
        item.elapsed = item.elapsed + deltaTime

        local isDone
        if item.cutOff == "finish" then
            local ok, done = pcall(effect.isDone, effect)
            isDone = (ok and done == true) or item.elapsed > item.limit
        else
            local progress = math.min(item.elapsed / item.duration, 1)
            if item.cutOff == "pitch" then
                setPitch(effect, item.semitones + (MIN_SEMITONES - item.semitones) * progress)
            end

            setVolume(effect, item.volume * (1 - progress))
            isDone = progress >= 1
        end

        if isDone then
            destroyEffect(effect)
            table.remove(stopping, index)
        end
    end
end

--- Shows the playhead in the `time` and `frame` properties. The widget remembers what it wrote, so a `time` that differs from it was set by someone else and is a jump.
---@param widget ReGui.VideoWidget
function sm.regui.video.publishTime(widget)
    local manifest = widget.videoManifest
    local frameRate = manifest and manifest.frameRate or 30
    local lastFrame = manifest and manifest.totalTicks - 1 or 0
    local frame = math.min(math.floor(widget.videoTime * frameRate + 1e-6), lastFrame)

    widget.propertyValues.time = widget.videoTime
    widget.propertyValues.frame = frame
    widget.propertyValues.lastFrame = lastFrame
    widget.videoTimeWritten = widget.videoTime
    widget.videoFrameWritten = frame
end

--- Moves the playhead of a video widget to a time in seconds, limited to the video. The soundtrack restarts there when the video is playing.
---@param widget ReGui.VideoWidget
---@param seconds number
function sm.regui.video.setTime(widget, seconds)
    local manifest = widget.videoManifest
    local duration = manifest and manifest.totalTicks / manifest.frameRate or 0

    widget.videoTime = math.max(0, math.min(seconds, duration))
    sm.regui.video.publishTime(widget)
    widget.videoFinished = false
    widget.videoEntry = 0

    if widget.playing then
        -- The sheets of the new place are not loaded yet: the playhead waits for them, and the soundtrack with it.
        sm.regui.video.stopSound(widget, "immediate")
        widget.videoHold = sm.regui.video.constants.jumpHold
        widget.videoHoldSound = true
    end
end

local function findRoot(widget)
    local root = widget
    while root.parent do
        root = root.parent
    end

    return root
end

--- Moves every playing video on and draws the ones whose picture changed. The editor and the in-game tool of the library call it every frame; call
--- it yourself when the library's tool is not part of the running game.
---@param deltaTime number Seconds since the last call.
function sm.regui.video.update(deltaTime)
    local dirty = nil

    advanceStopping(deltaTime)

    for widget in pairs(sm.regui.video.players) do
        if widget.isDestroyed then
            sm.regui.video.stopSound(widget, "immediate")
            sm.regui.video.players[widget] = nil
        elseif widget.playing and widget.videoManifest then
            local manifest = widget.videoManifest
            local frameRate = manifest.frameRate
            local duration = manifest.totalTicks / frameRate

            -- Switching `sound` while the video plays starts or stops the soundtrack at the playhead.
            if widget.sound ~= widget.videoSoundOn then
                widget.videoSoundOn = widget.sound
                if widget.sound then
                    sm.regui.video.startSound(widget, widget.videoTime)
                else
                    sm.regui.video.stopSound(widget)
                end
            end

            sm.regui.video.applySound(widget)

            -- A video that has just started or jumped waits a moment for its first sheets; its soundtrack starts when the picture does.
            local holding = false
            if widget.videoHold and widget.videoHold > 0 then
                widget.videoHold = widget.videoHold - deltaTime
                holding = widget.videoHold > 0
                if not holding then
                    widget.videoHold = nil
                    if widget.videoHoldSound then
                        widget.videoHoldSound = nil
                        sm.regui.video.startSound(widget, widget.videoTime)
                    end
                end
            end

            -- A soundtrack that could not be made when the video started (the editor reads a mod's effects a moment after it shows its layout) is tried again.
            if widget.sound and not widget.videoEffect and manifest.audio and manifest.audio.effect and manifest.audio.effect ~= "" then
                widget.videoRetryAge = (widget.videoRetryAge or 0) + deltaTime
                if widget.videoRetryAge >= 0.5 then
                    widget.videoRetryAge = 0
                    sm.regui.video.startSound(widget, widget.videoTime)
                end
            end

            -- A soundtrack that played to its end while the picture goes on (a `pitch` above 1 plays it faster than the picture) starts again at the playhead.
            local effect = widget.videoEffect
            if effect and not holding then
                widget.videoSoundAge = (widget.videoSoundAge or 0) + deltaTime
                if widget.videoSoundAge > 0.5 then
                    local ok, playing = pcall(effect.isPlaying, effect)
                    if ok and not playing and widget.videoTime < duration - 0.1 then
                        sm.regui.video.startSound(widget, widget.videoTime)
                    end
                end
            end
            if not holding then
                widget.videoTime = widget.videoTime + deltaTime * widget.speed
            end
            if widget.videoTime >= duration then
                if widget.loop then
                    widget.videoTime = widget.videoTime % duration

                    -- The soundtrack of the run that ended stops the way `cutOff` says (it is a little longer than the picture), and the next run
                    -- is a new effect.
                    sm.regui.video.stopSound(widget)
                    sm.regui.video.startSound(widget, widget.videoTime)
                else
                    widget.videoTime = duration
                    widget.playing = false
                    widget.videoFinished = true
                    sm.regui.video.stopSound(widget)

                    local callback = widget.videoOnEnded
                    if callback then
                        local ok, message = pcall(callback, widget)
                        if not ok then
                            print("[ReGui] The onEnded callback of '" .. widget.name .. "' failed: " .. tostring(message))
                        end
                    end
                end
            end

            sm.regui.video.publishTime(widget)

            local entry = sm.regui.video.findEntry(manifest, math.min(math.floor(widget.videoTime * frameRate), manifest.totalTicks - 1))
            if entry ~= widget.videoEntry then
                widget.videoEntry = entry

                dirty = dirty or {}
                dirty[findRoot(widget)] = true
            end
        end
    end

    if dirty then
        for root in pairs(dirty) do
            if root.gui and not root.isDestroyed then
                root:render()
            end
        end
    end
end

--- Called by the library every frame. Moves the videos on.
---@param deltaTime number Seconds since the last call.
function sm.regui.update(deltaTime)
    sm.regui.video.update(deltaTime)
end

--- Moves the videos on and draws the ones whose picture changed. The editor and the library's tool call it every frame; call it yourself when the library's tool is not part of the running game.
---@arg deltaTime Seconds since the last call.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "update",
    parameters = {
        { "deltaTime", "number" }
    }
})
