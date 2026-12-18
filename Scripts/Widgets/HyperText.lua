local function defineHyperText(name, widgetType, isCentered)
    local HyperTextClass = sm.regui.instances.defineInstanceClass(name, "ReGui.Label")
    HyperTextClass.widgetType = widgetType
    HyperTextClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

    function HyperTextClass:onInit()
        if isCentered then
            self:defineProperty("centerContent", { "boolean" })
        end
    end

    ---@param self ReGui.HyperTextLine
    function HyperTextClass.onCreate(self)
        HyperTextClass.super.onCreate(self)

        self.propertyValues.skin = "PanelEmpty"
        self.propertyValues.text = "Some <p color=\"#ffff00\">colored</p> text"

        if isCentered then
            self.propertyValues.centerContent = false
        end
    end

    ---@param self ReGui.HyperTextLine
    function HyperTextClass.onRender(self, parentWidth, parentHeight, isRoot)
        local layout = HyperTextClass.super.onRender(self, parentWidth, parentHeight, isRoot)
        layout.TextAlign = nil -- The widget lays its markup out itself.

        if self.centerContent or self.changedProperties.centerContent then
            layout.CenterContent = self.centerContent
        end

        return layout
    end

    return HyperTextClass
end

--- A line of text with markup, like `<p color="#ff8800">orange</p>`. It is centered when `centerContent` is on.
---@owner ReGui.HyperTextLine

--- Text with markup that wraps over several lines.
---@owner ReGui.HyperTextBox

---@property centerContent Whether the line is centered in the widget.
---@owner ReGui.HyperTextLine

defineHyperText("ReGui.HyperTextLine", "HyperTextLine", true)
defineHyperText("ReGui.HyperTextBox", "HyperTextBox", false)