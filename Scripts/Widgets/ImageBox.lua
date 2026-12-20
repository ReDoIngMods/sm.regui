--- The base of the widgets that show a picture: it has the skin and the click, and the subclass says which picture.
local ImageBoxClass = sm.regui.instances.defineInstanceClass("ReGui.ImageBox", "ReGui.GuiObject")
ImageBoxClass.widgetType = "ImageBox"
ImageBoxClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property skin    MyGUI skin the picture is drawn with.
---@property onClick Called with the name of the widget when it is clicked. The widget then takes the mouse.
function ImageBoxClass:onInit()
    self:setCreatable(false)

    self:defineProperty("skin",    { "string" })
    self:defineProperty("onClick", { "string" })
end

---@param self ReGui.ImageBox
function ImageBoxClass.onCreate(self)
    ImageBoxClass.super.onCreate(self)

    self.propertyValues.skin = "ImageBox"
end

---@param self ReGui.ImageBox
function ImageBoxClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ImageBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin

    if self.onClick ~= nil and self.onClick ~= "" then
        layout.onClick = self.onClick
        layout.NeedMouse = true
    end

    return layout
end
