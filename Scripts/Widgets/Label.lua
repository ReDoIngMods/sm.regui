local LabelClass = sm.regui.instances.defineClass("ReGui.Label", "A widget that shows text.", "ReGui.GuiObject")

LabelClass.widgetType = "TextBox"
LabelClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

function LabelClass:onInit()
    self:defineProperty("skin",            { "string"  }, "MyGUI skin the text is drawn on.")
    self:defineProperty("text",            { "string"  }, "The text. A `#{KEY}` is replaced by the translation of that key unless `localize` is off.")
    self:defineProperty("font",            { "string"  }, "Name of the font, like `SM_Text` or `SM_HeaderTiny`.")
    self:defineProperty("textColor",       { "Color"   }, "Colour of the text.")
    self:defineProperty("textAlign",       { "string"  }, "Where the text sits: Left, Center, Right, Top, Bottom, Top Left, HStretch and the other MyGUI alignments.")
    self:defineProperty("textShadow",      { "boolean" }, "Whether the text has a shadow.")
    self:defineProperty("textShadowColor", { "Color"   }, "Colour of the shadow.")
    self:defineProperty("localize",        { "boolean" }, "Whether `#{KEY}` in the text is replaced by a translation.")
end

function LabelClass:onCreate()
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

local function applyText(self, layout)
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
end

function LabelClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = LabelClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    applyText(self, layout)

    return layout
end
