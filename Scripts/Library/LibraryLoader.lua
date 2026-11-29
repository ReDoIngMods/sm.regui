REGUI_CONFIGURATION_DEBUG = true

local banner = [[
 ________  _____ ______       ________  _______   ________  ___  ___  ___
|\   ____\|\   _ \  _   \    |\   __  \|\  ___ \ |\   ____\|\  \|\  \|\  \
\ \  \___|\ \  \\\__\ \  \   \ \  \|\  \ \   __/|\ \  \___|\ \  \\\  \ \  \
 \ \_____  \ \  \\|__| \  \   \ \   _  _\ \  \_|/_\ \  \  __\ \  \\\  \ \  \
  \|____|\  \ \  \    \ \  \ __\ \  \\  \\ \  \_|\ \ \  \|\  \ \  \\\  \ \  \
    ____\_\  \ \__\    \ \__\\__\ \__\\ _\\ \_______\ \_______\ \_______\ \__\
   |\_________\|__|     \|__\|__|\|__|\|__|\|_______|\|_______|\|_______|\|__|
   \|_________|          Remaking MyGui in MyGui, while being better
]]

for line in banner:gmatch("[^\n]+") do
    print(line)
end

print("Scrap Mechanic: " .. sm.version)
print("ReGuiEditor detected: " .. (reguieditor and "true (" .. reguieditor.version .. ")" or "false"))

sm.regui = type(sm.regui) == "table" and sm.regui or {}

dofile("$CONTENT_DATA/Scripts/Library/MetaGenerator.lua")

local modules = sm.json.open("$CONTENT_DATA/Scripts/Modules/modules.json", true)
for _, modulePath in ipairs(modules.modules) do
    dofile(modulePath)

    print("Loaded module: " .. modulePath)
end

dofile("$CONTENT_DATA/Scripts/Library/InstanceManager.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/GuiObject.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Frame.lua")
dofile("$CONTENT_DATA/Scripts/Library/ReGuiInterface.lua")

InstanceManager.initializeClasses()

function sm.regui.getViewSize()
    -- local screenWidth, screenHeight = sm.gui.getScreenSize()
    -- local scale = (screenWidth / screenHeight) / (16 / 9)
        
    -- local viewWidth = 1280 * math.max(scale, 1)
    -- local viewHeight = 720 * math.max(1 / scale, 1)
    -- return viewWidth, viewHeight

    -- TODO: Check if this is accurate, this looks to be the 1:1 game impl.
    local screenWidth, screenHeight = sm.gui.getScreenSize()
    local scale = 720.0 / screenHeight

    return screenWidth * scale, screenHeight * scale
end

MetaGenerator.defineFunction(sm.regui, {
    name = "getViewSize",
    description = "Returns the size of the window in 720 coords, like `sm.jsonGui.getViewSize`, but without rounding.",
    returnType = "number, number"
})

REGUI_CONFIGURATION_INITIALIZED = true