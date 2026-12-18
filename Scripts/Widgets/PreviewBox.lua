--- Shows an item or a blueprint in 3D, like the game's own PreviewBox.
--- The editor draws a blueprint as boxes; in the game it is the real model.
local PreviewBoxClass = sm.regui.instances.defineInstanceClass("ReGui.PreviewBox", "ReGui.GuiObject")
PreviewBoxClass.widgetType = "PreviewBox"
PreviewBoxClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property itemPreview          The uuid of an item to show. Do not use it together with a blueprint.
---@property blueprintPreviewPath The path of a blueprint to show, like `$CONTENT_DATA/Blueprints/car/blueprint.json`.
function PreviewBoxClass:onInit()
    self:defineProperty("itemPreview",          { "string" })
    self:defineProperty("blueprintPreviewPath", { "string" })
end

---@param self ReGui.PreviewBox
function PreviewBoxClass.onCreate(self)
    PreviewBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(200, 200)
    self.propertyValues.itemPreview = ""
    self.propertyValues.blueprintPreviewPath = ""
end

---@param self ReGui.PreviewBox
function PreviewBoxClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = PreviewBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)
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
