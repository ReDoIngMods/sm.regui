local EditBoxClass = sm.regui.instances.defineClass("ReGui.EditBox", "A box of text that can be typed in, or a block of text that wraps.", "ReGui.Label")

EditBoxClass.widgetType = "EditBox"
EditBoxClass.layoutDefaults = { NeedKey = false, NeedMouse = true }

function EditBoxClass:onInit()
    self:defineProperty("readOnly",       { "boolean" }, "Whether the text can be selected but not changed.")
    self:defineProperty("static",         { "boolean" }, "Whether the box is plain text that cannot be selected, and sends no events.")
    self:defineProperty("password",       { "boolean" }, "Whether the text is shown as stars.")
    self:defineProperty("multiLine",      { "boolean" }, "Whether the text can have several lines.")
    self:defineProperty("wordWrap",       { "boolean" }, "Whether long lines wrap.")
    self:defineProperty("heightFromText", { "boolean" }, "Whether the height follows the wrapped text, instead of `size`.")
    self:defineProperty("maxTextLength",  { "integer" }, "The most characters the text can have; 0 for no limit.")
    self:defineProperty("onTextEdit",     { "string"  }, "Called with the name of the box and its text when the text changes.")
    self:defineProperty("onTextEnter",    { "string"  }, "Called with the name of the box and its text when Enter is pressed.")
end

function EditBoxClass:onCreate()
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

function EditBoxClass:onRender(parentWidth, parentHeight, isRoot)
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

    if self.onTextEdit ~= nil and self.onTextEdit ~= "" then
        layout.onTextEdit = self.onTextEdit
    end

    if self.onTextEnter ~= nil and self.onTextEnter ~= "" then
        layout.onTextEnter = self.onTextEnter
    end

    return layout
end
