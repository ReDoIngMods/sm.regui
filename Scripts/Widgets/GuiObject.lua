local GuiObjectClass = sm.regui.instances.defineClass("ReGui.GuiObject", "A widget with a position and a size relative to its parent.\nInherit from it to get them, and to render the children.")

function GuiObjectClass:onInit()
    self:setCreatable(false)

    self:defineProperty("position",    { "UDim2"   }, "Position relative to the parent.")
    self:defineProperty("size",        { "UDim2"   }, "Size relative to the parent.")
    self:defineProperty("anchorPoint", { "Vector2" }, "The point of the widget that position refers to, from (0, 0) (top left) to (1, 1) (bottom right).")
end

function GuiObjectClass:onCreate()
    self.propertyValues.position = sm.regui.UDim2.fromOffset(0, 0)
    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 100)
    self.propertyValues.anchorPoint = sm.regui.Vector2.new(0, 0)
end

function GuiObjectClass:onRender(parentWidth, parentHeight, isRoot)
    local width, height = self.size:resolve(parentWidth, parentHeight)
    local anchorPoint = self.anchorPoint

    local x, y = self.position:resolve(parentWidth, parentHeight)
    x = x - anchorPoint.x * width
    y = y - anchorPoint.y * height

    local children = {}
    for _, child in ipairs(self:getChildren()) do
        children[#children + 1] = child.instanceClass.onRender(child, width, height, false)
    end

    local layout = {
        Type = "Widget",
        Name = self.name,
        x = x,
        y = y,
        width = width,
        height = height,
        LayoutRule = "Absolute",
        NeedMouse = false,
        InheritsPick = true
    }

    for name, value in pairs(self.customProperties) do
        if layout[name] == nil then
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
