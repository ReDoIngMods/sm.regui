dofile("$CONTENT_DATA/Scripts/Library/LibraryLoader.lua")

---@class LoaderToolClass : ToolClass
LoaderToolClass = class()

-- Runs after the scripts of the mods that use the library, so the pictures of a video are drawn after they changed it.
LoaderToolClass.executionOrder = 1000

-- SERVER --

function LoaderToolClass:server_onCreate()
    print("LoaderToolClass:server_onCreate")
end

function LoaderToolClass:server_onRefresh()
    print("LoaderToolClass:server_onRefresh")

    self:server_onCreate()
end

-- CLIENT --

function LoaderToolClass:client_onCreate()
    print("LoaderToolClass:client_onCreate")
end

--- Moves the videos on (`sm.regui.update`).
function LoaderToolClass:client_onUpdate(deltaTime)
    if sm.regui and sm.regui.update then
        sm.regui.update(deltaTime)
    end
end

function LoaderToolClass:client_onRefresh()
    print("LoaderToolClass:client_onRefresh")

    self:client_onCreate()
end