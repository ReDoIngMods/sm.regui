---@class DebugInteractableClass : ShapeClass
DebugInteractableClass = class()

-- CLIENT --

function DebugInteractableClass:client_onCreate()
    print("DebugInteractableClass:client_onCreate()")

end

function DebugInteractableClass:client_onInteract(character, state)
    if not state then return end
    
    self.gui = sm.regui.createGuiFromLayout("$CONTENT_DATA/Gui/test.relayout")
    self.gui:render()
end

function DebugInteractableClass:cl_onHandleMouseWheel(...)
    print("cl_onHandleMouseWheel", ...)
end

function DebugInteractableClass:client_onRefresh()
    self:client_onCreate()
end