--- A widget with a position and a size relative to its parent.
--- Inherit from it to get them, and to render the children.
local GuiObjectClass = sm.regui.instances.defineInstanceClass("ReGui.GuiObject")
-- The keys of a layout that a custom property cannot overwrite.
local PROTECTED_LAYOUT_KEYS = {
    x = true,
    y = true,
    width = true,
    height = true,
    Name = true,
    Childs = true,
    Anchor = true
}

---@property position    Position relative to the parent.
---@property size        Size relative to the parent.
---@property anchorPoint The point of the widget that position refers to, from (0, 0) (top left) to (1, 1) (bottom right).
---@property visible     Whether the widget and its children are shown.
---@property enabled     Whether the widget reacts to the mouse and the keyboard.
---@property alpha       How opaque the widget is, from 0 (invisible) to 1.
---@property color       The colour the widget is tinted with.
---@property layoutRule  How the children are placed: Absolute, Horizontal, Vertical, Grid, Center or HorizontalRight.
---@property layoutOrder The place among its siblings when a layout component orders them: smaller comes first.
function GuiObjectClass:onInit()
    self:setCreatable(false)

    self:defineProperty("position",    { "UDim2"   })
    self:defineProperty("size",        { "UDim2"   })
    self:defineProperty("anchorPoint", { "Vector2" })
    self:defineProperty("visible",     { "boolean" })
    self:defineProperty("enabled",     { "boolean" })
    self:defineProperty("alpha",       { "number"  })
    self:defineProperty("color",       { "Color"   })
    self:defineProperty("layoutRule",  { "string"  })
    self:defineProperty("layoutOrder", { "integer" })

    self:setPropertyOptions("layoutRule", { "Absolute", "Horizontal", "Vertical", "Grid", "Center", "HorizontalRight" })
end

---@param self ReGui.GuiObject
function GuiObjectClass.onCreate(self)
    self.propertyValues.position = sm.regui.UDim2.fromOffset(0, 0)
    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 100)
    self.propertyValues.anchorPoint = sm.regui.Vector2.new(0, 0)
    self.propertyValues.visible = true
    self.propertyValues.enabled = true
    self.propertyValues.alpha = 1
    self.propertyValues.color = sm.color.new(1, 1, 1, 1)
    self.propertyValues.layoutRule = "Absolute"
    self.propertyValues.layoutOrder = 0
end

---@param self ReGui.GuiObject
function GuiObjectClass.onRender(self, parentWidth, parentHeight, isRoot)
    local placement = self.layoutPlacement
    self.layoutPlacement = nil

    local x,     y      = 0, 0
    local width, height = 0, 0
    if placement then
        x,     y      = placement.x,     placement.y
        width, height = placement.width, placement.height
    else
        x,     y      = self.position:resolve(parentWidth, parentHeight)
        width, height = sm.regui.uiLayout.resolveChildSize(self, parentWidth, parentHeight)

        local anchorPoint = self.anchorPoint
        x = x - anchorPoint.x * width
        y = y - anchorPoint.y * height
    end

    local children = sm.regui.uiLayout.renderChildren(self, width, height)

    local layoutRule = self.layoutRule
    if sm.regui.uiLayout.hasLayoutComponent(self) then
        layoutRule = "Absolute"
    end

    local instanceClass = self.instanceClass
    local widgetType = self.customProperties.Type or instanceClass.widgetType or "Widget"

    local layout = {
        Type = widgetType,
        Name = self.name,

        x = x,
        y = y,
        width = width,
        height = height,

        LayoutRule = layoutRule
    }

    if widgetType == "Widget" then
        layout.NeedMouse = false
        layout.InheritsPick = true
    end

    if instanceClass.layoutDefaults then
        for key, value in pairs(instanceClass.layoutDefaults) do
            layout[key] = value
        end
    end

    layout.Visible = self.visible and not (placement and placement.visible == false)
    layout.Enabled = self.enabled

    layout.Alpha = self.alpha

    layout.Colour = sm.regui.getGuiColor(self.color)

    for name, value in pairs(self.customProperties) do
        if not PROTECTED_LAYOUT_KEYS[name] then
            layout[name] = value
        end
    end

    if isRoot then
        layout.Anchor = "Top Left"
    end

    if #children > 0 then
        layout.Childs = children
    end

    return layout
end
