--- A box of text that can be typed in, or a block of text that wraps.
local EditBoxClass = sm.regui.instances.defineInstanceClass("ReGui.EditBox", "ReGui.Label")
EditBoxClass.widgetType = "EditBox"
EditBoxClass.layoutDefaults = {
    NeedKey = false,
    NeedMouse = true
}

---@property readOnly       Whether the text can be selected but not changed.
---@property static         Whether the box is plain text that cannot be selected, and sends no events.
---@property password       Whether the text is shown as stars.
---@property multiLine      Whether the text can have several lines.
---@property wordWrap       Whether long lines wrap.
---@property heightFromText Whether the height follows the wrapped text, instead of `size`.
---@property maxTextLength  The most characters the text can have; 0 for no limit.
---@property onTextEdit     Called with the name of the box and its text when the text changes.
---@property onTextEnter    Called with the name of the box and its text when Enter is pressed.
function EditBoxClass:onInit()
    self:defineProperty("readOnly",       { "boolean" })
    self:defineProperty("static",         { "boolean" })
    self:defineProperty("password",       { "boolean" })
    self:defineProperty("multiLine",      { "boolean" })
    self:defineProperty("wordWrap",       { "boolean" })
    self:defineProperty("heightFromText", { "boolean" })
    self:defineProperty("maxTextLength",  { "integer" })
    self:defineProperty("onTextEdit",     { "string"  })
    self:defineProperty("onTextEnter",    { "string"  })
end

---@param self ReGui.EditBox
function EditBoxClass.onCreate(self)
    EditBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(200, 28)
    self.propertyValues.skin = "EditBox"
    self.propertyValues.text = ""
    self.propertyValues.readOnly = false
    self.propertyValues.static = false
    self.propertyValues.password = false
    self.propertyValues.multiLine = false
    self.propertyValues.wordWrap = false
    self.propertyValues.heightFromText = false
    self.propertyValues.maxTextLength = 0
end

---@param self ReGui.EditBox
function EditBoxClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = EditBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    local flags = {
        ReadOnly = self.readOnly,
        Static = self.static,
        Password = self.password,
        MultiLine = self.multiLine,
        WordWrap = self.wordWrap,
        HeightFromText = self.heightFromText
    }

    local changed = self.changedProperties
    local flagProperties = { MultiLine = "multiLine", WordWrap = "wordWrap", HeightFromText = "heightFromText" }
    for key, enabled in pairs(flags) do
        if enabled or changed[flagProperties[key] or ""] then
            layout[key] = enabled
        end
    end

    if self.maxTextLength > 0 or changed.maxTextLength then
        layout.MaxTextLength = self.maxTextLength
    end

    if self.onTextEdit  ~= nil and self.onTextEdit  ~= "" then layout.onTextEdit  = self.onTextEdit  end
    if self.onTextEnter ~= nil and self.onTextEnter ~= "" then layout.onTextEnter = self.onTextEnter end

    return layout
end
