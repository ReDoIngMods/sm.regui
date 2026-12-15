local internal = LoaderClass.internal

---Collects the names from `root` down to `target`, which is how the editor's JsonGui finds the widget that was built for an instance.
---@param instance ReGui.Instance
---@param target ReGui.Instance
---@param path string[]
---@return boolean found
local function getNamePath(instance, target, path)
    path[#path + 1] = instance.name

    if instance == target then
        return true
    end

    for _, child in ipairs(instance.childList) do
        if getNamePath(child, target, path) then
            return true
        end
    end

    path[#path] = nil
    return false
end

---Picks a name for a pasted widget that no sibling has: `Frame1` becomes `Frame2` when `Frame1` is taken.
---@param parent ReGui.Instance
---@param name string
---@return string
local function getFreeName(parent, name)
    local taken = {}
    for _, child in ipairs(parent.childList) do
        taken[child.name] = true
    end

    if not taken[name] then
        return name
    end

    local stem = name:gsub("%d+$", "")
    local number = 1
    while taken[stem .. number] do
        number = number + 1
    end

    return stem .. number
end

---Called when the editor opens the create menu. Lists the types of widget that the user can create inside another widget.
---@param parentUniqueId Uuid? When given, only the types the widget accepts as a new child are listed.
---@return { type: string, displayName: string, category: string }[] widgetTypes The type name, the name to show for it and its category, sorted by display name.
function LoaderClass:getWidgetTypes(parentUniqueId)
    local parent
    if parentUniqueId ~= nil then
        parent = self.gui and internal.findInstance(self.gui, parentUniqueId)
        if not parent or not parent.instanceClass.childrenAllowed then
            return {}
        end
    end

    local widgetTypes = {}
    for typeName, instanceClass in pairs(sm.regui.instances.getClasses()) do
        if instanceClass.creatable and instanceClass.parentable then
            local isComponent = instanceClass.isComponent == true
            local isAccepted = true

            if parent and isComponent then
                for _, child in ipairs(parent:getChildren()) do
                    local childClass = child.instanceClass

                    if childClass.uniqueKind == instanceClass.uniqueKind or (instanceClass.layoutKind and childClass.layoutKind) then
                        isAccepted = false
                        break
                    end
                end
            end

            if isAccepted then
                widgetTypes[#widgetTypes + 1] = {
                    type = typeName,
                    displayName = instanceClass:getDisplayName(),
                    category = isComponent and "UI Components" or "Widgets"
                }
            end
        end
    end

    table.sort(widgetTypes, function(a, b)
        if a.displayName ~= b.displayName then
            return a.displayName < b.displayName
        end

        return a.type < b.type
    end)

    return widgetTypes
end

---Called when the user creates a widget in the explorer.
---@param parentUniqueId Uuid The unique ID of the widget that gets the new widget as its last child.
---@param widgetType string The type of the widget to create, one of `getWidgetTypes`.
---@return Uuid? uniqueId The unique ID of the new widget, or nil if it could not be created.
function LoaderClass:createWidget(parentUniqueId, widgetType)
    if not self.gui then
        return nil
    end

    local parent = internal.findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = internal.snapshotInstance(self.gui)
    local success, widget = pcall(parent.createWidget, parent, widgetType)
    if not success then
        print("Failed to create " .. tostring(widgetType) .. ": " .. tostring(widget))
        return nil
    end

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "creating " .. widget.name)
    return widget.uniqueId
end

---Called when the user deletes a widget in the explorer. The widget's children are deleted with it.
---@param uniqueId Uuid The unique ID of the widget to delete. The root cannot be deleted.
---@return boolean success Whether the widget was deleted.
function LoaderClass:deleteWidget(uniqueId)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = internal.findInstance(self.gui, uniqueId)
    if not widget then
        return false
    end

    local name = widget.name

    local snapshot = internal.snapshotInstance(self.gui)
    local success, errorMessage = pcall(widget.destroy, widget)
    if not success then
        print("Failed to delete " .. name .. ": " .. tostring(errorMessage))
        return false
    end

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "deleting " .. name)
    return true
end

---Called when the editor needs to draw the selection over the render view.
---@param uniqueId Uuid The unique ID of the widget.
---@return { x: number, y: number, width: number, height: number }? bounds The rectangle the widget really got when it was drawn, in render target pixels, or nil if it was not drawn.
function LoaderClass:getWidgetBounds(uniqueId)
    if not self.gui then
        return nil
    end

    local widget = internal.findInstance(self.gui, uniqueId)
    if not widget then
        return nil
    end

    local path = {}
    if not getNamePath(self.gui, widget, path) then
        return nil
    end

    -- Ask the gui instead of calculating: skins and the anchoring of the root move widgets in ways the layout does not say.
    local x, y, width, height = self.gui.gui:getWidgetBounds(path)
    if not x then
        return nil
    end

    return {
        x = x,
        y = y,
        width = width,
        height = height
    }
end

---Called when the user drops a widget in the explorer. Gives it a new parent and a place among the children of that parent.
---@param uniqueId Uuid The unique ID of the widget to move. The root cannot be moved.
---@param parentUniqueId Uuid The unique ID of the new parent. It cannot be the widget or one of its descendants.
---@param index integer The place of the widget in the children of the new parent once it moved, starting at 1. Clamped to the list.
---@return boolean success Whether the widget was moved.
function LoaderClass:moveWidget(uniqueId, parentUniqueId, index)
    if not self.gui or self.gui.uniqueId == uniqueId then
        return false
    end

    local widget = internal.findInstance(self.gui, uniqueId)
    local parent = internal.findInstance(self.gui, parentUniqueId)
    if not widget or not parent then
        return false
    end

    local snapshot = internal.snapshotInstance(self.gui)
    local success, errorMessage = pcall(function()
        widget.parent = parent

        local children = parent.childList
        for position, child in ipairs(children) do
            if child == widget then
                table.remove(children, position)
                break
            end
        end

        table.insert(children, math.max(1, math.min(index, #children + 1)), widget)
    end)

    if not success then
        print("Failed to move " .. widget.name .. ": " .. tostring(errorMessage))
        return false
    end

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "moving " .. widget.name)
    return true
end

---Called when the user copies or cuts widgets. They wait, each with its descendants, to be pasted together.
---@param uniqueIds Uuid[] The unique IDs of the widgets, none inside another. The root cannot be copied.
---@return boolean success
function LoaderClass:copyWidgets(uniqueIds)
    if not self.gui or #uniqueIds == 0 then
        return false
    end

    local clipboard = {}
    for _, uniqueId in ipairs(uniqueIds) do
        if self.gui.uniqueId == uniqueId then
            return false
        end

        local widget = internal.findInstance(self.gui, uniqueId)
        if not widget then
            return false
        end

        clipboard[#clipboard + 1] = internal.snapshotInstance(widget)
    end

    self.clipboard = clipboard
    return true
end

---Called when the user pastes. The copies are the last children of the parent and get new unique IDs. One undo step.
---@param parentUniqueId Uuid The unique ID of the widget that gets the copies.
---@return Uuid[]? uniqueIds The unique IDs of the copies, or nil if nothing was pasted.
function LoaderClass:pasteWidgets(parentUniqueId)
    if not self.gui or not self.clipboard then
        return nil
    end

    local parent = internal.findInstance(self.gui, parentUniqueId)
    if not parent then
        return nil
    end

    local snapshot = internal.snapshotInstance(self.gui)
    local success, copies = pcall(function()
        local created = {}
        for _, data in ipairs(self.clipboard) do
            local copy = internal.buildInstance(data, parent, false)
            copy.name = getFreeName(parent, data.propertyValues.name or copy.name)

            created[#created + 1] = copy
        end

        return created
    end)

    if not success then
        print("Failed to paste: " .. tostring(copies))

        internal.restoreSnapshot(self, snapshot)
        return nil
    end

    local uniqueIds = {}
    for _, copy in ipairs(copies) do
        uniqueIds[#uniqueIds + 1] = copy.uniqueId
    end

    internal.commitChange(self, snapshot)
    internal.renderAfter(self.gui, "pasting " .. #uniqueIds .. " widget(s)")
    return uniqueIds
end

---Called when the user clicks the render view, to select what is drawn there.
---@param mousePositionX number The X position of the mouse in the render view, in render target pixels.
---@param mousePositionY number The Y position of the mouse in the render view.
---@return Uuid? uniqueId The unique ID of the widget under the mouse position, or nil if no widget is under the mouse.
function LoaderClass:getWidgetUnderMouse(mousePositionX, mousePositionY)
    if not self.gui then
        return nil
    end

    local path = self.gui.gui:getWidgetPathAt(mousePositionX, mousePositionY)
    if not path or path[1] ~= self.gui.name then
        return nil
    end

    -- Follow the names for as long as they lead to widgets of the layout: what is drawn below that, like a skin, belongs to the last one.
    local instance = self.gui
    for index = 2, #path do
        local nextInstance
        for _, child in ipairs(instance.childList) do
            if child.name == path[index] then
                nextInstance = child
                break
            end
        end

        if not nextInstance then
            break
        end

        instance = nextInstance
    end

    if instance == self.gui then
        return nil
    end

    return instance.uniqueId
end
