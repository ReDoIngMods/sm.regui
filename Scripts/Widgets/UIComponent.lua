--- A widget modifier without a picture of its own: it changes how its parent lays out or sizes widgets.
local UIComponentClass = sm.regui.instances.defineInstanceClass("ReGui.UIComponent")
UIComponentClass.isComponent = true
UIComponentClass.resolveOrder = 0

function UIComponentClass:onInit()
    self:setCreatable(false)
    self:setChildrenAllowed(false)
    self:setCustomPropertiesAllowed(false)
end

function UIComponentClass.canBeChildOf(instance, parent)
    local instanceClass = instance.instanceClass
    for _, sibling in ipairs(parent.childList) do
        if sibling ~= instance then
            local siblingClass = sibling.instanceClass
            if siblingClass.uniqueKind == instanceClass.uniqueKind or (instanceClass.layoutKind and siblingClass.layoutKind) then
                return false, "A widget can have only one UI component of this kind."
            end
        end
    end

    return true
end

-- The functiosn below are ALL stubs --

--- Changes the size of the widget the component belongs to, after its own size has been resolved.
--- Components with a lower `resolveOrder` run first.
---@param width number
---@param height number
---@return number width, number height
---@param self ReGui.UIComponent
---@diagnostic disable-next-line: unused-local
function UIComponentClass.onResolveSize(self, width, height)
    return width, height
end

--- The space the widget keeps clear around itself, which a layout of its parent respects.
---@param containerWidth number
---@param containerHeight number
---@return number left, number top, number right, number bottom
---@param self ReGui.UIComponent
---@diagnostic disable-next-line: unused-local
function UIComponentClass.onGetMargin(self, containerWidth, containerHeight)
    return 0, 0, 0, 0
end

--- The space the widget keeps clear inside itself, around its children.
---@param width number The width of the widget.
---@param height number The height of the widget.
---@return number left, number top, number right, number bottom
---@param self ReGui.UIComponent
---@diagnostic disable-next-line: unused-local
function UIComponentClass.onGetPadding(self, width, height)
    return 0, 0, 0, 0
end

--- Positions the drawn children of the widget. Only a component with `layoutKind` is asked to.
--- Fills `placements[child]` with `x`, `y`, `width` and `height`, and `visible = false` to hide a child.
---@param items ReGui.Instance[] The children to place, in layout order.
---@param originX number
---@param originY number
---@param width number The width of the area inside the padding.
---@param height number The height of the area inside the padding.
---@param placements table<ReGui.Instance, table>
---@param self ReGui.UIComponent
---@diagnostic disable-next-line: unused-local
function UIComponentClass.onPlaceChildren(self, items, originX, originY, width, height, placements)
    error(self.instanceClass.typename .. " onPlaceChildren is unimplemented.", 2)
end

---@param self ReGui.UIComponent
---@diagnostic disable-next-line: unused-local
function UIComponentClass.onRender(self)
    return nil
end
