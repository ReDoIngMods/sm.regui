local internal = LoaderClass.internal

local MAX_UNDO_STEPS = 100

---Copies a widget with its descendants into plain tables. The values are shared, not cloned: a property is replaced when it changes.
---@param instance ReGui.Instance
---@return table snapshot
function internal.snapshotInstance(instance)
    local propertyValues = {}
    for key, value in pairs(instance.propertyValues) do
        if key ~= "parent" then
            propertyValues[key] = value
        end
    end

    local customProperties = {}
    for key, value in pairs(instance.customProperties) do
        customProperties[key] = value
    end

    local changedProperties = {}
    for key in pairs(instance.changedProperties) do
        changedProperties[key] = true
    end

    local children = {}
    for index, child in ipairs(instance.childList) do
        children[index] = internal.snapshotInstance(child)
    end

    return {
        type = instance.instanceClass.typename,
        uniqueId = instance.uniqueId,
        propertyValues = propertyValues,
        customProperties = customProperties,
        changedProperties = changedProperties,
        children = children
    }
end

---Builds a widget from a snapshot.
---@param data table
---@param parent ReGui.Instance
---@param keepUniqueIds boolean Whether the widgets keep the unique IDs of the snapshot; a paste needs new ones.
---@return ReGui.Instance
function internal.buildInstance(data, parent, keepUniqueIds)
    local instance = sm.regui.instances.create(data.type)

    for key, value in pairs(data.propertyValues) do
        instance.propertyValues[key] = value
    end

    for key, value in pairs(data.customProperties) do
        instance.customProperties[key] = value
    end

    for key in pairs(data.changedProperties) do
        instance.changedProperties[key] = true
    end

    if keepUniqueIds then
        instance.uniqueId = data.uniqueId
    end

    instance.parent = parent

    for _, child in ipairs(data.children) do
        internal.buildInstance(child, instance, keepUniqueIds)
    end

    return instance
end

---@param self table
---@return { undo: table[], redo: table[], groupDepth: integer, groupSnapshot: table?, groupChanged: boolean }
local function getHistory(self)
    if not self.history then
        self.history = { undo = {}, redo = {}, groupDepth = 0, groupChanged = false }
    end

    return self.history
end

---Gives the snapshot the version it stands for, and the layout a new one. Saving remembers a version; the layout is unsaved while it is another.
---@param self table
---@param snapshot table The layout from before the change.
local function recordVersion(self, snapshot)
    local current = self.currentVersion or 0
    local nextVersion = self.nextVersion or 1

    snapshot.version = current
    self.currentVersion = nextVersion
    self.nextVersion = nextVersion + 1
end

local function pushUndo(history, snapshot)
    history.undo[#history.undo + 1] = snapshot
    if #history.undo > MAX_UNDO_STEPS then
        table.remove(history.undo, 1)
    end

    history.redo = {}
end

---Records that the layout changed. `snapshot` is the layout from before the change; inside a change group the group has its own snapshot.
---@param self table
---@param snapshot table
function internal.commitChange(self, snapshot)
    local history = getHistory(self)
    if history.groupDepth > 0 then
        history.groupChanged = true
        return
    end

    recordVersion(self, snapshot)
    pushUndo(history, snapshot)
end

---Draws the layout again after the editor changed it. A failure is printed, not thrown: the change itself already happened.
---@param gui ReGui.ReGuiInterface
---@param action string What changed, for the message.
function internal.renderAfter(gui, action)
    -- Forced: the widgets get every property again, so what the layout says is what is drawn, whatever an earlier render left.
    local success, errorMessage = pcall(gui.render, gui, true)
    if not success then
        print("Failed to render after " .. action .. ": " .. tostring(errorMessage))
    end
end

---Restores the layout to a snapshot: the children of the root are rebuilt with the same unique IDs, so the selection survives.
---@param self table
---@param snapshot table
function internal.restoreSnapshot(self, snapshot)
    local root = self.gui
    root:clearAllChildren()

    for key in pairs(root.propertyValues) do
        if key ~= "parent" then
            root.propertyValues[key] = nil
        end
    end

    for key, value in pairs(snapshot.propertyValues) do
        root.propertyValues[key] = value
    end

    for _, child in ipairs(snapshot.children) do
        internal.buildInstance(child, root, true)
    end

    internal.renderAfter(root, "restoring the layout")
end

---Called when the editor starts a change that is made of several calls, like moving a widget by changing its position and size.
---They become one undo step. Every call needs an `endChangeGroup`.
function LoaderClass:beginChangeGroup()
    local history = getHistory(self)
    if history.groupDepth == 0 and self.gui then
        history.groupSnapshot = internal.snapshotInstance(self.gui)
        history.groupChanged = false
    end

    history.groupDepth = history.groupDepth + 1
end

function LoaderClass:endChangeGroup()
    local history = getHistory(self)
    history.groupDepth = math.max(0, history.groupDepth - 1)

    if history.groupDepth == 0 and history.groupChanged and history.groupSnapshot then
        recordVersion(self, history.groupSnapshot)
        pushUndo(history, history.groupSnapshot)
    end

    if history.groupDepth == 0 then
        history.groupSnapshot = nil
        history.groupChanged = false
    end
end

---@return boolean success Whether there was a change to undo.
function LoaderClass:undo()
    local history = getHistory(self)
    local snapshot = table.remove(history.undo)
    if not snapshot or not self.gui then
        return false
    end

    local current = internal.snapshotInstance(self.gui)
    current.version = self.currentVersion or 0
    history.redo[#history.redo + 1] = current

    internal.restoreSnapshot(self, snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

---@return boolean success Whether there was a change to redo.
function LoaderClass:redo()
    local history = getHistory(self)
    local snapshot = table.remove(history.redo)
    if not snapshot or not self.gui then
        return false
    end

    local current = internal.snapshotInstance(self.gui)
    current.version = self.currentVersion or 0
    history.undo[#history.undo + 1] = current

    internal.restoreSnapshot(self, snapshot)
    self.currentVersion = snapshot.version or 0
    return true
end

---Called by the editor to enable its undo, redo and paste commands.
---@return { canUndo: boolean, canRedo: boolean, canPaste: boolean, isDirty: boolean } state
function LoaderClass:getHistoryState()
    local history = getHistory(self)
    return {
        canUndo = #history.undo > 0,
        canRedo = #history.redo > 0,
        canPaste = self.clipboard ~= nil,
        isDirty = (self.currentVersion or 0) ~= (self.savedVersion or 0)
    }
end

---Called after the editor wrote the layout to a file: the layout counts as unchanged until the next change.
function LoaderClass:markSaved()
    self.savedVersion = self.currentVersion or 0
end
