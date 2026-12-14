local PROTECTED_LAYOUT_KEYS = { x = true, y = true, width = true, height = true, Name = true, Childs = true, Anchor = true }

local function isWhite(color)
    return color.r == 1 and color.g == 1 and color.b == 1 and color.a == 1
end

---Writes a colour the way a JsonGui layout wants it: four numbers from 0 to 1, like `"1 0.5 0 1"`.
---@param color Color
---@return string
function sm.regui.getGuiColor(color)
    return string.format("%.6g %.6g %.6g %.6g", color.r, color.g, color.b, color.a)
end

MetaGenerator.defineFunction(sm.regui, {
    name = "getGuiColor",
    description = "Writes a colour the way a JsonGui layout wants it: four numbers from 0 to 1, like `\"1 0.5 0 1\"`.",
    parameters = {
        { "color", "Color", "The colour." }
    },
    returnType = "string"
})

local GuiObjectClass = sm.regui.instances.defineClass("ReGui.GuiObject", "A widget with a position and a size relative to its parent.\nInherit from it to get them, and to render the children.")

function GuiObjectClass:onInit()
    self:setCreatable(false)

    self:defineProperty("position",    { "UDim2"   }, "Position relative to the parent.")
    self:defineProperty("size",        { "UDim2"   }, "Size relative to the parent.")
    self:defineProperty("anchorPoint", { "Vector2" }, "The point of the widget that position refers to, from (0, 0) (top left) to (1, 1) (bottom right).")
    self:defineProperty("visible",     { "boolean" }, "Whether the widget and its children are shown.")
    self:defineProperty("enabled",     { "boolean" }, "Whether the widget reacts to the mouse and the keyboard.")
    self:defineProperty("alpha",       { "number"  }, "How opaque the widget is, from 0 (invisible) to 1.")
    self:defineProperty("color",       { "Color"   }, "The colour the widget is tinted with.")
    self:defineProperty("layoutRule",  { "string"  }, "How the children are placed: Absolute, Horizontal, Vertical, Grid, Center or HorizontalRight.")
    self:defineProperty("layoutOrder", { "integer" }, "The place among its siblings when a layout component orders them: smaller comes first.")

    self:setPropertyOptions("layoutRule", { "Absolute", "Horizontal", "Vertical", "Grid", "Center", "HorizontalRight" })
end

function GuiObjectClass:onCreate()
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

function GuiObjectClass:onRender(parentWidth, parentHeight, isRoot)
    local placement = self.layoutPlacement
    self.layoutPlacement = nil

    local x, y, width, height
    if placement then
        x, y, width, height = placement.x, placement.y, placement.width, placement.height
    else
        local UILayout = sm.regui.UILayout
        width, height = UILayout.resolveSize(self, parentWidth, parentHeight)
        local anchorPoint = self.anchorPoint

        x, y = self.position:resolve(parentWidth, parentHeight)
        x = x - anchorPoint.x * width
        y = y - anchorPoint.y * height
    end

    local children = sm.regui.UILayout.renderChildren(self, width, height)

    local layoutRule = self.layoutRule
    if sm.regui.UILayout.hasLayoutComponent(self) then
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

    -- A plain widget only holds its children. The other types are left as the game defaults them, unless the class says otherwise.
    if widgetType == "Widget" then
        layout.NeedMouse = false
        layout.InheritsPick = true
    end

    if instanceClass.layoutDefaults then
        for key, value in pairs(instanceClass.layoutDefaults) do
            layout[key] = value
        end
    end

    -- Always written: a key that is left out keeps what the last render set, so turning it back on would not show.
    layout.Visible = self.visible and not (placement and placement.visible == false)
    layout.Enabled = self.enabled

    layout.Alpha = self.alpha

    if not isWhite(self.color) then
        layout.Colour = sm.regui.getGuiColor(self.color)
    end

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
