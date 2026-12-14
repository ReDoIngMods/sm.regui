local ButtonClass = sm.regui.instances.defineClass("ReGui.Button", "A widget that can be clicked, with a caption.", "ReGui.Label")

ButtonClass.widgetType = "Button"
ButtonClass.layoutDefaults = { NeedKey = false }

---The callbacks are names of functions on the script that owns the gui, like in JsonGui.
local CALLBACKS = {
    { "onClick", "Called with the name of the button when it is clicked." },
    { "onPressed", "Called with the name of the button and the position of the mouse when the button is pressed." },
    { "onReleased", "Called with the name of the button and the position of the mouse when the button is released." },
    { "onDrag", "Called with the name of the button and the position of the mouse while the button is dragged." },
    { "onMouseWheel", "Called with the name of the button and the scroll amount when the wheel turns over the button." }
}

function ButtonClass:onInit()
    self:defineProperty("selected", { "boolean" }, "Whether the button is shown as selected.")

    for _, callback in ipairs(CALLBACKS) do
        self:defineProperty(callback[1], { "string" }, callback[2])
    end
end

function ButtonClass:onCreate()
    ButtonClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 34)
    self.propertyValues.skin = "PrimaryButton"
    self.propertyValues.text = "Button"
    self.propertyValues.font = "SM_Button"
    self.propertyValues.textAlign = "Center"
    self.propertyValues.selected = false
end

function ButtonClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = ButtonClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    if self.selected or self.changedProperties.selected then
        layout.StateSelected = self.selected
    end

    for _, callback in ipairs(CALLBACKS) do
        local name = self[callback[1]]
        if name ~= nil and name ~= "" then
            layout[callback[1]] = name
        end
    end

    return layout
end
