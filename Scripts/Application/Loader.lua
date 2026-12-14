dofile("$CONTENT_DATA/Scripts/Library/LibraryLoader.lua")
dofile("$CONTENT_DATA/Scripts/Application/LayoutFormats.lua")

LoaderClass = class()

LoaderClass.internal = {}
local internal = LoaderClass.internal

internal.WIDGET_TYPE_NAMESPACE = sm.uuid.new("5b9d6f0e-3c1a-4e57-9a52-0f6c2d8e7a41")

internal.BASE_TYPE_NAME = "ReGui.Instance"

internal.TYPE_NAMESPACE = "ReGui"

internal.RELAYOUT_VERSION = 3

---@param instance ReGui.Instance
---@param uniqueId Uuid
---@return ReGui.Instance?
function internal.findInstance(instance, uniqueId)
    if instance.uniqueId == uniqueId then
        return instance
    end

    for _, child in ipairs(instance:getChildren()) do
        local found = internal.findInstance(child, uniqueId)
        if found then
            return found
        end
    end

    return nil
end

---Called when the editor is starting up.
function LoaderClass:init()
    if self.gui then
        self.gui = nil
    end
end

---Called when the script reloads. The layout stays: its widgets are built again from the new scripts, with the same unique IDs, so the selection and the undo history survive.
function LoaderClass:refresh()
    local old = self.gui
    if not old then
        return
    end

    local copied, snapshot = pcall(internal.snapshotInstance, old)
    local created, gui = pcall(sm.regui.createGui)
    if not copied or not created then
        print("Failed to keep the layout while the scripts reloaded: " .. tostring(copied and gui or snapshot))
        return
    end

    self.gui = gui
    internal.restoreSnapshot(self, snapshot)
    pcall(old.destroy, old)
end

---Called when the editor is updating.
---@param deltaTime number The time in seconds since the last update.
function LoaderClass:update(deltaTime)

end

---Called on a 40 TPS interval. Recommended to put your non-render logic here.
function LoaderClass:tick()

end

---Called when the editor has no layout: starts an empty one, a root interface without children.
---@return boolean success
function LoaderClass:newLayout()
    local success, gui = pcall(sm.regui.createGui)
    if not success then
        print("Failed to create an empty layout: " .. tostring(gui))
        return false
    end

    if self.gui then
        self.gui:destroy()
    end

    self.gui = gui
    self.history = nil
    self.currentVersion = 0
    self.nextVersion = 1
    self.savedVersion = 0
    self.gui:render()

    return true
end

---Called when the editor wants to load a new layout
---A `.relayout` is read as it is. A JsonGui `.gui` and a GuiInterface `.layout` are converted to one.
---@param layoutPath string The path to the layout file to load.
---@return boolean success Whether the layout was successfully loaded. If false, the editor will not load the layout.
function LoaderClass:loadLayout(layoutPath)
    local success, gui = pcall(function()
        return sm.regui.createGuiFromLayoutData(LayoutFormats.readAsRelayout(layoutPath), layoutPath)
    end)

    if not success then
        print("Failed to create GUI from layout " .. layoutPath .. ": " .. gui)
        return false
    end

    if self.gui then
        self.gui:destroy()
    end

    self.gui = gui
    self.history = nil
    self.currentVersion = 0
    self.nextVersion = 1
    self.savedVersion = 0
    self.gui:render()

    return true
end

---Called when the editor wants to get the layout tree for the current layout. This is used to display the Explorer panel in the editor.
---@return ReGuiEditor.LayoutTreeNode? layoutTreeRoot The root of the layout tree for the current layout, or nil if the layout tree is not available.
function LoaderClass:getLayoutTree()
    --return nil
    if not self.gui then
        return nil
    end

    ---@param child ReGui.Instance
    ---@return ReGuiEditor.LayoutTreeNode
    local function iterator(child)
        local output = {}
        output.uniqueId = child.uniqueId
        output.type = child.instanceClass.typename
        output.typeDisplayName = child.instanceClass:getDisplayName()
        output.name = child.name
        output.allowsChildren = child.instanceClass.childrenAllowed ~= false
        output.children = {}

        for index, grandchild in ipairs(child:getChildren()) do
            output.children[index] = iterator(grandchild)
        end

        return output
    end

    return iterator(self.gui)
end

dofile("$CONTENT_DATA/Scripts/Application/Loader/Properties.lua")
dofile("$CONTENT_DATA/Scripts/Application/Loader/History.lua")
dofile("$CONTENT_DATA/Scripts/Application/Loader/Serialization.lua")
dofile("$CONTENT_DATA/Scripts/Application/Loader/Widgets.lua")
