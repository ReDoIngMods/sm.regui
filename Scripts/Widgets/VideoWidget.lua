--- A widget that plays a video made by the video converter of the ReGui editor (File > Convert Video).
local VideoWidgetClass = sm.regui.instances.defineInstanceClass("ReGui.VideoWidget", "ReGui.ImageBox")
VideoWidgetClass:setDisplayName("Video")

-- What a widget keeps while it plays (none of it is saved in the layout).
---@class ReGui.VideoWidget
---@field videoManifest table? The video.json of the video, with its tables for finding a picture by time.
---@field videoSource string The `source` the manifest was read for.
---@field videoFolder string The video folder as a `$CONTENT_<id>` path.
---@field videoFailed boolean Whether reading the video failed.
---@field videoFrameWritten integer The `frame` the widget last wrote itself.
---@field videoTimeWritten number The `time` the widget last wrote itself; another value means a jump.
---@field videoEntry integer The entry of the timeline on screen.
---@field videoFinished boolean Whether the video played to its end.
---@field videoRetryAge number? Seconds since the soundtrack was last tried again.
---@field videoKey integer? The unique frame of the I-frame that is on screen.
---@field videoWarmed table<string, integer>? In the editor: for each sheet file, how far the editor was asked to get it ready: 1 in the cache, 2 in memory.
---@field videoShown integer? The unique frame that is on screen.
---@field videoCellSheets table? The sheet of each cell that P-frames have changed since the I-frame, by cell.
---@field videoCellTiles table? The tile of each of those cells.
---@field videoCurKey integer? The I-frame drawn last.
---@field videoPrevKey integer? The I-frame drawn before that; it is drawn underneath the current one, for as long as the game has not brought the current one in.
---@field videoHold number? Seconds the playhead still waits for the sheets of a start or jump.
---@field videoHoldSound boolean? Whether the soundtrack starts when the wait is over.
---@field videoStarted boolean Whether the soundtrack was started for this run of playing.
---@field videoEffect Effect? The playing soundtrack.
---@field videoSoundAge number? Seconds since the soundtrack was started.
---@field videoSoundOn boolean? The `sound` the soundtrack was last started or stopped for.
---@field videoVolumeApplied number? The volume the soundtrack was last given.
---@field videoPitchApplied number? The pitch (in semitones) the soundtrack was last given.
---@field videoOnEnded fun(video: ReGui.VideoWidget)? Called when the video ends.

---@property source      The video folder, like `$CONTENT_DATA/Videos/intro.revideo`. `$CONTENT_DATA` is the mod that builds the interface.
---@property time        The playhead: seconds into the video. It follows the video while it plays; set it to jump to a time (limited to the length of the video).
---@property frame       The playhead as a frame number, from 0: the slider. It moves with `time`, and setting it jumps to that frame.
---@property lastFrame   The number of the last frame of the video. It is the end of the `frame` slider; changing it does nothing.
---@property playing     Whether the video is playing. A video that is set to play starts at the first draw.
---@property loop        Whether the video starts again when it ends.
---@property speed       How fast it plays; 1 is normal speed.
---@property sound       Whether the soundtrack plays with the picture (when the video has one and the game can play it).
---@property volume      How loud the soundtrack is: 1 is as converted, 0 is silent, up to 2 is twice as loud. Needs a video converted with the editor of this version.
---@property pitch       The pitch of the soundtrack as a factor on top of `speed`: 2 is an octave higher. The sound plays faster as it goes higher, so anything but 1 drifts away from the picture.
---@property cutOff      How the soundtrack stops when the video pauses, ends or loops: `fade` lowers the volume, `immediate` stops it at once, `pitch` lowers the pitch (and the volume) like a record that slows down, `finish` lets the sound play to its end. `fade` and `pitch` last `fadeTime` seconds.
---@property fadeTime    How long a `fade` or `pitch` cut-off takes, in seconds.
---@property preloadTime How many seconds of video ahead of the playhead are loaded early, so showing a sheet does not stall. A busy video needs about two; more costs memory (a sheet is about 15 MB of texture at 720p).
---@property memoryMode  `window` loads only the sheets around the playhead early; `resident` loads each sheet when it is first shown and keeps it.
function VideoWidgetClass:onInit()
    self:defineProperty("source",      { "string"  })
    self:defineProperty("time",        { "number"  })
    self:defineProperty("frame",       { "integer" })
    self:defineProperty("lastFrame",   { "integer" })
    self:defineProperty("playing",     { "boolean" })
    self:defineProperty("loop",        { "boolean" })
    self:defineProperty("speed",       { "number"  })
    self:defineProperty("sound",       { "boolean" })
    self:defineProperty("volume",      { "number"  })
    self:defineProperty("pitch",       { "number"  })
    self:defineProperty("cutOff",      { "string"  })
    self:defineProperty("fadeTime",    { "number"  })
    self:defineProperty("preloadTime", { "number"  })
    self:defineProperty("memoryMode",  { "string"  })

    self:setPropertyOptions("memoryMode", { "window", "resident" })
    self:setPropertyPicker("source", "video")
    self:setPropertyOptions("cutOff", { "fade", "immediate", "pitch", "finish" })
    self:setPropertyRange("frame", 0, "lastFrame")
    self:setPropertyRange("speed", 0, 4)
    self:setPropertyRange("volume", 0, 2)
    self:setPropertyRange("pitch", 0.25, 4)
    self:setPropertyRange("fadeTime", 0, 2)
    self:setPropertyRange("preloadTime", 0, 8)

    --- The seconds into the video.
    self:defineField("videoTime", "number")

    --- Starts the video, or continues it. A video that ended starts again from the beginning.
    self:defineMethod("play", function(video)
        if video.videoFinished then
            video.videoTime = 0
            video.videoFinished = false
        end

        video.playing = true
        sm.regui.video.startSound(video, video.videoTime)
    end)

    --- Pauses the video where it is.
    self:defineMethod("pause", function(video)
        video.playing = false
        sm.regui.video.stopSound(video)
    end)

    --- Stops the video and goes back to the first picture.
    self:defineMethod("stop", function(video)
        video.playing = false
        video.videoFinished = false
        sm.regui.video.setTime(video, 0)
        sm.regui.video.stopSound(video)

        local root = video
        while root.parent do
            root = root.parent
        end

        if root.gui then
            root:render()
        end
    end)

    --- Jumps to a time in the video, in seconds from the start (limited to the length of the video). The sound restarts there when the video is playing.
    ---@arg seconds The time to jump to, in seconds from the start.
    self:defineMethod("seek", function(video, seconds)
        sm.regui.video.setTime(video, seconds)
    end, nil, { { "seconds", "number" } })

    --- The length of the video in seconds; 0 when it could not be read.
    self:defineMethod("getDuration", function(video)
        local manifest = video.videoManifest
        if not manifest then
            return 0
        end

        return manifest.totalTicks / manifest.frameRate
    end, "number")

    --- Whether the video is playing.
    self:defineMethod("isPlaying", function(video)
        return video.playing
    end, "boolean")

    --- Whether the video played to its end (a video that loops never does).
    self:defineMethod("isFinished", function(video)
        return video.videoFinished == true
    end, "boolean")

    --- Sets the function that is called with the widget when the video ends. Nil removes it.
    ---@arg callback Called with the widget, or nil to remove it.
    self:defineMethod("setOnEnded", function(video, callback)
        video.videoOnEnded = callback
    end, nil, { { "callback", "fun(video: ReGui.VideoWidget)|nil" } })
end

---@param self ReGui.VideoWidget
function VideoWidgetClass.onCreate(self)
    VideoWidgetClass.super.onCreate(self)

    local constants = sm.regui.video.constants

    self.propertyValues.size = sm.regui.UDim2.fromOffset(640, 360)
    self.propertyValues.source = ""
    self.propertyValues.time = 0
    self.propertyValues.frame = 0
    self.propertyValues.lastFrame = 0
    self.propertyValues.playing = false
    self.propertyValues.loop = false
    self.propertyValues.speed = 1
    self.propertyValues.sound = true
    self.propertyValues.volume = 1
    self.propertyValues.pitch = 1
    self.propertyValues.cutOff = "fade"
    self.propertyValues.fadeTime = 0.1
    self.propertyValues.preloadTime = constants.defaultPreloadTime
    self.propertyValues.memoryMode = constants.defaultMemoryMode

    self.videoTime = 0
    self.videoTimeWritten = 0
    self.videoFrameWritten = 0
    self.videoEntry = 0
    self.videoFinished = false
end

--- Reads the video that `source` names, once per change of `source`.
---@param self ReGui.VideoWidget
local function prepare(self)
    if self.videoSource == self.source and self.videoManifest ~= nil then
        return self.videoManifest
    end

    if self.videoSource == self.source and self.videoFailed then
        return nil
    end

    -- The folder is made explicit now: `$CONTENT_DATA` is the mod whose script is running, and later it may be another one.
    local folder = resolveContentData(self.source)
    if folder:sub(-1) == "/" then
        folder = folder:sub(1, -2)
    end

    self.videoSource = self.source
    self.videoFolder = folder
    self.videoManifest = self.source ~= "" and sm.regui.video.load(folder) or nil
    self.videoFailed = self.videoManifest == nil
    self.videoEntry = 0
    self.videoTime = 0
    self.videoFinished = false
    self.videoShown = nil
    self.videoKey = nil
    self.videoWarmed = nil
    self.videoCurKey = nil
    self.videoPrevKey = nil

    return self.videoManifest
end

---@param self ReGui.VideoWidget
function VideoWidgetClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = VideoWidgetClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    local manifest = prepare(self)
    if not manifest then
        return layout
    end

    sm.regui.video.players[self] = true

    -- A `time` or `frame` that is not what the widget wrote last was set by someone else: a jump.
    if self.time ~= self.videoTimeWritten then
        sm.regui.video.setTime(self, self.time)
    elseif self.frame ~= self.videoFrameWritten then
        sm.regui.video.setTime(self, self.frame / manifest.frameRate + 1e-6)
    end

    if self.playing and not self.videoStarted then
        self.videoStarted = true
        self.videoSoundOn = self.sound
        -- The first sheets are asked for below; the picture and the soundtrack start once they have had a moment.
        local hold = sm.regui.video.constants.startHold
        if hold > 0 then
            self.videoHold = hold
            self.videoHoldSound = true
        else
            sm.regui.video.startSound(self, self.videoTime)
        end
    elseif not self.playing then
        -- Unchecking `playing` only changes the property; the soundtrack has to be stopped here.
        self.videoStarted = false
        sm.regui.video.stopSound(self)
    end

    local tick = math.min(math.floor(self.videoTime * manifest.frameRate), manifest.totalTicks - 1)
    local entry = sm.regui.video.findEntry(manifest, tick)
    self.videoEntry = entry

    local unique = manifest.timeline[entry][1]
    local keyUnique, cellSheets, cellTiles = sm.regui.video.cellsAt(self, manifest, unique)
    local sheet, tile = sm.regui.video.locate(manifest, keyUnique)
    if not sheet then
        return layout
    end

    -- The picture before this one is drawn underneath it: a sheet the game has not brought in yet draws nothing, and then the picture before shows
    -- through instead of the background.
    if keyUnique ~= self.videoCurKey then
        self.videoPrevKey = self.videoCurKey
        self.videoCurKey = keyUnique
    end

    local underSheet, underTile = nil, nil
    if self.videoPrevKey and self.videoPrevKey ~= keyUnique then
        underSheet, underTile = sm.regui.video.locate(manifest, self.videoPrevKey)
    end

    local function setPicture(target, pictureSheet, pictureTile)
        target.ImageTexture = self.videoFolder .. "/" .. pictureSheet.file
        if pictureSheet.count > 1 then
            -- One picture of the sheet, by its rectangle. The tiles have a gutter of repeated edge pixels around them, so filtering at the border
            -- of the picture reads its own pixels and not those of the next tile.
            local x, y, width, height = sm.regui.video.tileRect(manifest, pictureSheet, pictureTile)

            target.ImageCoord = x .. " " .. y .. " " .. width .. " " .. height
            target.ImageTile = width .. " " .. height
            target.ImageIndex = 0
        end
    end

    if underSheet then
        setPicture(layout, underSheet, underTile)
        local front = {
            Type = "ImageBox",
            Skin = "ImageBox",
            Name = self.name .. "Front",
            x = 0,
            y = 0,
            width = layout.width,
            height = layout.height,
            NeedMouse = false,
            NeedKey = false
        }
        setPicture(front, sheet, tile)
        layout.Childs = layout.Childs or {}
        layout.Childs[#layout.Childs + 1] = front
    else
        setPicture(layout, sheet, tile)
    end

    -- A P-frame is drawn as the I-frame it follows with the cells that changed since then on top of it: each is a child that shows its part of a sheet.
    if manifest.block and manifest.block > 0 then
        local scaleX = layout.width / manifest.width
        local scaleY = layout.height / manifest.height
        local children = nil
        for cell = 0, manifest.cellCount - 1 do
            local sheetIndex = cellSheets[cell]
            if sheetIndex then
                local cellSheet = manifest.sheets[sheetIndex + 1]
                local x, y, width, height, pictureX, pictureY = sm.regui.video.cellRect(manifest, cellSheet, cellTiles[cell], cell)

                -- The cell lies over the same part of the widget as it does of the picture; the edges are rounded the same way on both sides of a cell.
                local left = math.floor(pictureX * scaleX + 0.5)
                local top = math.floor(pictureY * scaleY + 0.5)
                local right = math.floor((pictureX + width) * scaleX + 0.5)
                local bottom = math.floor((pictureY + height) * scaleY + 0.5)

                children = children or layout.Childs or {}
                children[#children + 1] = {
                    Type = "ImageBox",
                    Skin = "ImageBox",
                    Name = self.name .. "Cell" .. cell,
                    x = left,
                    y = top,
                    width = right - left,
                    height = bottom - top,
                    NeedMouse = false,
                    NeedKey = false,
                    ImageTexture = self.videoFolder .. "/" .. cellSheet.file,
                    ImageCoord = x .. " " .. y .. " " .. width .. " " .. height,
                    ImageTile = width .. " " .. height,
                    ImageIndex = 0
                }
            end
        end

        layout.Childs = children or layout.Childs
    end

    -- The editor loads a picture on the thread that draws, so a sheet that is first asked for while the video plays stalls it. Threads of the editor
    -- decode the sheets of the next seconds beforehand. The ones a little before the sheets that are requested below stay in memory as pixels, so that
    -- loading them is only an upload; those further on only go into the cache, so that they are a read when their turn comes.
    local warm = reguieditor and reguieditor.video and reguieditor.video.warmTexture
    if warm and self.preloadTime > 0 then
        self.videoWarmed = self.videoWarmed or {}
        local perSecond = manifest.frameRate * math.max(self.speed, 1)
        local constants = sm.regui.video.constants
        local keepUntil = tick + math.ceil((self.preloadTime + constants.keepExtraTime) * perSecond)
        local warmUntil = tick + math.ceil((self.preloadTime + constants.warmExtraTime) * perSecond)
        -- Asking costs the editor a path lookup each; a few per drawing spread a sudden busy stretch over the next ones.
        local budget = constants.warmCallsPerRender
        local warmEntry = entry
        while budget > 0 and warmEntry <= #manifest.timeline and manifest.starts[warmEntry] <= warmUntil do
            local keep = manifest.starts[warmEntry] <= keepUntil
            for _, wanted in ipairs(sm.regui.video.sheetsOf(manifest, manifest.timeline[warmEntry][1])) do
                local state = keep and 2 or 1
                if budget > 0 and (self.videoWarmed[wanted.file] or 0) < state then
                    self.videoWarmed[wanted.file] = state
                    warm(self.videoFolder .. "/" .. wanted.file, keep)
                    budget = budget - 1
                end
            end

            warmEntry = warmEntry + 1
        end
    end

    -- The sheets that come next are drawn by 1x1 invisible widgets one frame early, so that the game has decoded them when they are shown.
    local constants = sm.regui.video.constants
    if self.memoryMode == "window" and self.preloadTime > 0 and constants.preloadUseful then
        local preload = {}
        local seen = { [sheet.file] = true }
        for cell = 0, (manifest.cellCount or 0) - 1 do
            local sheetIndex = cellSheets[cell]
            if sheetIndex then
                seen[manifest.sheets[sheetIndex + 1].file] = true
            end
        end

        -- The window is in video time, so it is longer in wall time when the video plays slower and shorter when it plays faster.
        local lastTick = tick + math.ceil(self.preloadTime * manifest.frameRate * math.max(self.speed, 1))
        local ahead = entry + 1
        local wrapped = 0
        while #preload < constants.maxPreloadSheets do
            -- A looping video goes on with its start, whose sheets the window has let go of by then.
            if ahead > #manifest.timeline then
                if not self.loop or wrapped >= manifest.totalTicks then
                    break
                end

                ahead = 1
                wrapped = wrapped + manifest.totalTicks
            end

            if manifest.starts[ahead] + wrapped > lastTick and #preload >= constants.minPreloadSheets then
                break
            end

            for _, wanted in ipairs(sm.regui.video.sheetsOf(manifest, manifest.timeline[ahead][1])) do
                if not seen[wanted.file] and #preload < constants.maxPreloadSheets then
                    seen[wanted.file] = true
                    preload[#preload + 1] = {
                        Type = "ImageBox",
                        Skin = "ImageBox",
                        -- Named by the sheet, so a sheet keeps its widget (and is decoded once) for as long as it is ahead of the playhead.
                        Name = self.name .. "Preload" .. wanted.index,
                        x = 0,
                        y = 0,
                        width = 1,
                        height = 1,
                        Alpha = constants.preloadAlpha,
                        NeedMouse = false,
                        NeedKey = false,
                        ImageTexture = self.videoFolder .. "/" .. wanted.file
                    }
                end
            end

            ahead = ahead + 1
        end

        if #preload > 0 then
            layout.Childs = layout.Childs or {}
            for _, child in ipairs(preload) do
                layout.Childs[#layout.Childs + 1] = child
            end
        end
    end

    return layout
end
