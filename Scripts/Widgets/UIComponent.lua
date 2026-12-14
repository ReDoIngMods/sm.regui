local UIComponentClass = sm.regui.instances.defineClass("ReGui.UIComponent",
    "A widget modifier without a picture of its own: it changes how its parent lays out or sizes widgets.")

function UIComponentClass:onInit()
    self:setCreatable(false)
    self:setChildrenAllowed(false)
    self:setCustomPropertiesAllowed(false)
end

UIComponentClass.isComponent = true

---A widget holds at most one component of each kind, and at most one layout component.
UIComponentClass.canBeChildOf = function(instance, parent)
    local instanceClass = instance.instanceClass
    for _, sibling in ipairs(parent.childList) do
        if sibling ~= instance then
            local siblingClass = sibling.instanceClass
            if siblingClass.uniqueKind == instanceClass.uniqueKind
                or (instanceClass.layoutKind and siblingClass.layoutKind) then
                return false, "A widget can have only one UI component of this kind."
            end
        end
    end

    return true
end

function UIComponentClass:onRender()
    return nil
end
