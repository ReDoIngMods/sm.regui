--- A widget that can be clicked, with a caption.
local ButtonClass = sm.regui.instances.defineInstanceClass("ReGui.Button", "ReGui.Label")
ButtonClass.widgetType = "Button"
ButtonClass.layoutDefaults = {
    NeedKey = false
}

local CALLBACKS = { "onClick", "onPressed", "onReleased", "onDrag", "onMouseWheel" }

---@property selected     Whether the button is shown as selected.
---@property onClick      Called with the name of the button when it is clicked.
---@property onPressed    Called with the name of the button and the position of the mouse when the button is pressed.
---@property onReleased   Called with the name of the button and the position of the mouse when the button is released.
---@property onDrag       Called with the name of the button and the position of the mouse while the button is dragged.
---@property onMouseWheel Called with the name of the button and the scroll amount when the wheel turns over the button.
function ButtonClass:onInit()
    self:defineProperty("selected",     { "boolean" })
    self:defineProperty("onClick",      { "string"  })
    self:defineProperty("onPressed",    { "string"  })
    self:defineProperty("onReleased",   { "string"  })
    self:defineProperty("onDrag",       { "string"  })
    self:defineProperty("onMouseWheel", { "string"  })
end

---@param self ReGui.Button
function ButtonClass.onCreate(self)
    ButtonClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 35)
    self.propertyValues.skin = "PrimaryButton"
    self.propertyValues.text = "Button"
    self.propertyValues.font = "SM_Button"
    self.propertyValues.textAlign = "Center"
    self.propertyValues.selected = false
end

---@param self ReGui.Button
function ButtonClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ButtonClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    if self.selected or self.changedProperties.selected then
        layout.StateSelected = self.selected
    end

    for _, callback in ipairs(CALLBACKS) do
        local name = self[callback]
        if name ~= nil and name ~= "" then
            layout[callback] = name
        end
    end

    return layout
end
