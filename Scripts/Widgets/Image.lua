--- A widget that shows a picture.
local ImageClass = sm.regui.instances.defineInstanceClass("ReGui.Image", "ReGui.ImageBox")

---@property image         Path of the picture, relative to the GUI image folders, like `gui_icon_popup_alert.png`.
---@property imageResource Name of an image resource set, like `ItemIconsSetSurvival0`. Used with `imageGroup` and `imageName`.
---@property imageGroup    Group in the resource set, like `ItemIcons`.
---@property imageName     Picture in the group, like the uuid of an item.
function ImageClass:onInit()
    self:defineProperty("image",         { "string" })
    self:defineProperty("imageResource", { "string" })
    self:defineProperty("imageGroup",    { "string" })
    self:defineProperty("imageName",     { "string" })
end

---@param self ReGui.Image
function ImageClass.onCreate(self)
    ImageClass.super.onCreate(self)

    self.propertyValues.image = ""
    self.propertyValues.imageResource = ""
    self.propertyValues.imageGroup = ""
    self.propertyValues.imageName = ""
end

---@param self ReGui.Image
function ImageClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ImageClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    if self.image ~= "" or self.changedProperties.image then
        layout.ImageTexture = self.image
    end

    if self.imageResource ~= "" or self.changedProperties.imageResource then
        layout.ImageResource = self.imageResource
        layout.ImageGroup = self.imageGroup
        layout.ImageName = self.imageName
    end

    return layout
end
