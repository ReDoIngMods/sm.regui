local function defineHyperText(name, description, widgetType)
    local HyperTextClass = sm.regui.instances.defineClass(name, description, "ReGui.Label")

    HyperTextClass.widgetType = widgetType
    HyperTextClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

    function HyperTextClass:onCreate()
        HyperTextClass.super.onCreate(self)

        self.propertyValues.skin = "PanelEmpty"
        self.propertyValues.text = "Some <p color=\"#ffff00\">colored</p> text"
    end

    function HyperTextClass:onRender(parentWidth, parentHeight, isRoot)
        local layout = HyperTextClass.super.onRender(self, parentWidth, parentHeight, isRoot)

        -- The widget lays its markup out itself.
        layout.TextAlign = nil

        if self.centerContent or self.changedProperties.centerContent then
            layout.CenterContent = self.centerContent
        end

        return layout
    end

    return HyperTextClass
end

local HyperTextLineClass = defineHyperText("ReGui.HyperTextLine", "A line of text with markup, like `<p color=\"#ff8800\">orange</p>`. It is centered when `centerContent` is on.", "HyperTextLine")

function HyperTextLineClass:onInit()
    self:defineProperty("centerContent", { "boolean" }, "Whether the line is centered in the widget.")
end

local createLine = HyperTextLineClass.onCreate

function HyperTextLineClass:onCreate()
    createLine(self)

    self.propertyValues.centerContent = false
end

defineHyperText("ReGui.HyperTextBox", "Text with markup that wraps over several lines.", "HyperTextBox")
