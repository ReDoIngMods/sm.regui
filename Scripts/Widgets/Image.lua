local ImageClass = sm.regui.instances.defineClass("ReGui.Image", "A widget that shows a picture.", "ReGui.GuiObject")

ImageClass.widgetType = "ImageBox"
ImageClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

function ImageClass:onInit()
    self:defineProperty("skin",          { "string" }, "MyGUI skin the picture is drawn with.")
    self:defineProperty("image",         { "string" }, "Path of the picture, relative to the GUI image folders, like `gui_icon_popup_alert.png`.")
    self:defineProperty("imageResource", { "string" }, "Name of an image resource set, like `ItemIconsSetSurvival0`. Used with `imageGroup` and `imageName`.")
    self:defineProperty("imageGroup",    { "string" }, "Group in the resource set, like `ItemIcons`.")
    self:defineProperty("imageName",     { "string" }, "Picture in the group, like the uuid of an item.")
    self:defineProperty("onClick",       { "string" }, "Called with the name of the image when it is clicked. The image then takes the mouse.")
end

function ImageClass:onCreate()
    ImageClass.super.onCreate(self)

    self.propertyValues.skin = "ImageBox"
    self.propertyValues.image = ""
    self.propertyValues.imageResource = ""
    self.propertyValues.imageGroup = ""
    self.propertyValues.imageName = ""
end

function ImageClass:onRender(parentWidth, parentHeight, isRoot)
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
