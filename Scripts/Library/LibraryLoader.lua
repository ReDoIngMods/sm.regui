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

dofile("$CONTENT_DATA/Scripts/Library/Helpers.lua")
dofile("$CONTENT_DATA/Scripts/Library/MetaGenerator.lua")
dofile("$CONTENT_DATA/Scripts/Library/WidgetDatabase.lua")

-- The types come first, the widgets last: everything in `ReGui/Widgets/Database/widgets.widgetdb`, as an addon has it.
sm.regui.widgetLoader.loadTypes()

dofile("$CONTENT_DATA/Scripts/Library/Meta.lua")
dofile("$CONTENT_DATA/Scripts/Library/Docs.lua")
dofile("$CONTENT_DATA/Scripts/Library/DocsGenerator.lua")
dofile("$CONTENT_DATA/Scripts/Library/GuiUtilities.lua")
dofile("$CONTENT_DATA/Scripts/Library/InstanceManager.lua")
dofile("$CONTENT_DATA/Scripts/Library/PropertyValues.lua")
dofile("$CONTENT_DATA/Scripts/Library/UILayout.lua")
dofile("$CONTENT_DATA/Scripts/Library/ReGuiInterface.lua")
dofile("$CONTENT_DATA/Scripts/Library/LayoutLoader.lua")
dofile("$CONTENT_DATA/Scripts/Library/VideoPlayer.lua")

dofile("$CONTENT_DATA/Scripts/Meta/EditorMeta.lua")

sm.regui.widgetLoader.loadWidgets()

REGUI_CONFIGURATION_INITIALIZED = true