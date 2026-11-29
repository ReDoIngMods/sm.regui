---@class DebugInteractableClass : ShapeClass
DebugInteractableClass = class()

-- CLIENT --

function DebugInteractableClass:client_onCreate()
    self.gui = sm.regui.createGui()
    
    local frame = self.gui:createFrame()
    frame.position = sm.regui.UDim2.fromScale(0, 0)
    frame.size = sm.regui.UDim2.fromScale(1, 1)
end

function DebugInteractableClass:client_onInteract(character, state)
    if not state then return end

    self.gui:render()
end

function DebugInteractableClass:cl_onHandleMouseWheel(...)
    print("cl_onHandleMouseWheel", ...)
end

function DebugInteractableClass:client_onRefresh()
    self:client_onCreate()
end