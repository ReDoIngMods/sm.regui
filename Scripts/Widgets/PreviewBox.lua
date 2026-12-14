local PreviewBoxClass = sm.regui.instances.defineClass("ReGui.PreviewBox", "Shows an item or a blueprint in 3D, like the game's own PreviewBox.\nThe editor draws a blueprint as boxes; in the game it is the real model.", "ReGui.GuiObject")

PreviewBoxClass.widgetType = "PreviewBox"
PreviewBoxClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

function PreviewBoxClass:onInit()
    self:defineProperty("itemPreview",          { "string" }, "The uuid of an item to show. Do not use it together with a blueprint.")
    self:defineProperty("blueprintPreviewPath", { "string" }, "The path of a blueprint to show, like `$CONTENT_DATA/Blueprints/car/blueprint.json`.")
end

function PreviewBoxClass:onCreate()
    PreviewBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(200, 200)
    self.propertyValues.itemPreview = ""
    self.propertyValues.blueprintPreviewPath = ""
end

function PreviewBoxClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = PreviewBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    -- A preview needs the Canvas skin. Inline blueprint data is a custom property called `BlueprintPreview`.
    layout.Skin = "Canvas"

    local changed = self.changedProperties
    if self.itemPreview ~= "" or changed.itemPreview then
        layout.ItemPreview = self.itemPreview
    end

    if self.itemPreview == "" and (self.blueprintPreviewPath ~= "" or changed.blueprintPreviewPath) then
        layout.BlueprintPreviewPath = self.blueprintPreviewPath
    end

    return layout
end
