--- A widget that shows a picture.
local ImageClass = sm.regui.instances.defineInstanceClass("ReGui.Image", "ReGui.GuiObject")
ImageClass.widgetType = "ImageBox"
ImageClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property skin          MyGUI skin the picture is drawn with.
---@property image         Path of the picture, relative to the GUI image folders, like `gui_icon_popup_alert.png`.
---@property imageResource Name of an image resource set, like `ItemIconsSetSurvival0`. Used with `imageGroup` and `imageName`.
---@property imageGroup    Group in the resource set, like `ItemIcons`.
---@property imageName     Picture in the group, like the uuid of an item.
---@property onClick       Called with the name of the image when it is clicked. The image then takes the mouse.
function ImageClass:onInit()
    self:defineProperty("skin",          { "string" })
    self:defineProperty("image",         { "string" })
    self:defineProperty("imageResource", { "string" })
    self:defineProperty("imageGroup",    { "string" })
    self:defineProperty("imageName",     { "string" })
    self:defineProperty("onClick",       { "string" })
end

---@param self ReGui.Image
function ImageClass.onCreate(self)
    ImageClass.super.onCreate(self)

    self.propertyValues.skin = "ImageBox"
    self.propertyValues.image = ""
    self.propertyValues.imageResource = ""
    self.propertyValues.imageGroup = ""
    self.propertyValues.imageName = ""
end

---@param self ReGui.Image
function ImageClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ImageClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin

    if self.image ~= "" or self.changedProperties.image then
        layout.ImageTexture = self.image
    end

    if self.imageResource ~= "" or self.changedProperties.imageResource then
        layout.ImageResource = self.imageResource
        layout.ImageGroup = self.imageGroup
        layout.ImageName = self.imageName
    end

    if self.onClick ~= nil and self.onClick ~= "" then
        layout.onClick = self.onClick
        layout.NeedMouse = true
    end

    return layout
end
