--- A widget that shows text.
local LabelClass = sm.regui.instances.defineInstanceClass("ReGui.Label", "ReGui.GuiObject")
LabelClass.widgetType = "TextBox"
LabelClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property skin            MyGUI skin the text is drawn on.
---@property text            The text. A `#{KEY}` is replaced by the translation of that key unless `localize` is off.
---@property font            Name of the font, like `SM_Text` or `SM_HeaderTiny`.
---@property textColor       Colour of the text.
---@property textAlign       Where the text sits: Left, Center, Right, Top, Bottom, Top Left, HStretch and the other MyGUI alignments.
---@property textShadow      Whether the text has a shadow.
---@property textShadowColor Colour of the shadow.
---@property localize        Whether `#{KEY}` in the text is replaced by a translation.
function LabelClass:onInit()
    self:defineProperty("skin",            { "string"  })
    self:defineProperty("text",            { "string"  })
    self:defineProperty("font",            { "string"  })
    self:defineProperty("textColor",       { "Color"   })
    self:defineProperty("textAlign",       { "string"  })
    self:defineProperty("textShadow",      { "boolean" })
    self:defineProperty("textShadowColor", { "Color"   })
    self:defineProperty("localize",        { "boolean" })
end

---@param self ReGui.Label
function LabelClass.onCreate(self)
    LabelClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 20)
    self.propertyValues.skin = "TextBox"
    self.propertyValues.text = "Label"
    self.propertyValues.font = "SM_Text"
    self.propertyValues.textColor = sm.color.new(1, 1, 1, 1)
    self.propertyValues.textAlign = "Left"
    self.propertyValues.textShadow = false
    self.propertyValues.textShadowColor = sm.color.new(0, 0, 0, 0.3)
    self.propertyValues.localize = true
end

---@param self ReGui.Label
function LabelClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = LabelClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin
    layout.Caption = self.text
    layout.FontName = self.font
    layout.TextAlign = self.textAlign
    layout.TextColour = sm.regui.getGuiColor(self.textColor)

    local changed = self.changedProperties
    if self.textShadow or changed.textShadow then
        layout.TextShadow = self.textShadow
        layout.TextShadowColour = sm.regui.getGuiColor(self.textShadowColor)
    end

    if not self.localize or changed.localize then
        layout.CaptionDisableReplacing = not self.localize
    end

    return layout
end
