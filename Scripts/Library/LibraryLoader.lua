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

-- The UI components need the editor to show enum properties.
if reguieditor then
    local major, minor = reguieditor.version:match("^(%d+)%.(%d+)")
    if tonumber(major) == 0 and tonumber(minor) < 2 then
        print("Warning: ReGuiEditor 0.2.0 or newer is needed for UI components, found " .. reguieditor.version .. ".")
    end
end

sm.regui = type(sm.regui) == "table" and sm.regui or {}

dofile("$CONTENT_DATA/Scripts/Library/Helpers.lua")
dofile("$CONTENT_DATA/Scripts/Library/MetaGenerator.lua")

local modules = sm.json.open("$CONTENT_DATA/Scripts/Modules/modules.json", true)
for _, modulePath in ipairs(modules.modules) do
    dofile(modulePath)

    print("Loaded module: " .. modulePath)
end

dofile("$CONTENT_DATA/Scripts/Library/InstanceManager.lua")
dofile("$CONTENT_DATA/Scripts/Library/UILayout.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/GuiObject.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIComponent.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Frame.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Label.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Button.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/EditBox.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Image.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/ProgressBar.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/ScrollView.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/HyperText.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/Window.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/PreviewBox.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/EffectBox.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/HorizontalSliderBox.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/JsonContainerBox.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIPadding.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIMargin.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIAspectRatioConstraint.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UISizeConstraint.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIFlexItem.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIListLayout.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIGridLayout.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UIPageLayout.lua")
dofile("$CONTENT_DATA/Scripts/Widgets/UITableLayout.lua")
dofile("$CONTENT_DATA/Scripts/Library/ReGuiInterface.lua")
dofile("$CONTENT_DATA/Scripts/Library/LayoutLoader.lua")

function sm.regui.getViewSize()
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