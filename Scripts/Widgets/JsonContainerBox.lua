--- A grid of the items of a container (`sm.container`). Items are dragged between boxes, and with shift they go to the drop container.
local ContainerBoxClass = sm.regui.instances.defineInstanceClass("ReGui.JsonContainerBox", "ReGui.GuiObject")
ContainerBoxClass.widgetType = "JsonContainerBox"
ContainerBoxClass.layoutDefaults = {
    NeedKey = false
}

---@property containerId           The id of the container to show. -1 shows none.
---@property dropContainerId       The id of the container that items go to when they are shift clicked. -1 is none.
---@property itemSize              The size of a slot.
---@property containerSize         How many slots wide and high the grid is. 0 fills the widget.
---@property containerOffset       Where the grid is from the top left of the widget.
---@property addScrollSlider       Whether a slider scrolls the grid.
---@property sliderSize            The size of the slider.
---@property sliderOffset          Where the slider is from the top left of the widget.
---@property itemEndDragCallback   Called with the name of the box, the id of the container and the slot when an item is dragged out of the box.
---@property automaticTransactions Whether the box moves and swaps the items itself when they are dragged around.
function ContainerBoxClass:onInit()
    self:defineProperty("containerId",            { "number"  })
    self:defineProperty("dropContainerId",        { "number"  })
    self:defineProperty("itemSize",               { "Vector2" })
    self:defineProperty("containerSize",          { "Vector2" })
    self:defineProperty("containerOffset",        { "Vector2" })
    self:defineProperty("addScrollSlider",        { "boolean" })
    self:defineProperty("sliderSize",             { "Vector2" })
    self:defineProperty("sliderOffset",           { "Vector2" })
    self:defineProperty("itemEndDragCallback",    { "string"  })
    self:defineProperty("automaticTransactions",  { "boolean" })
end

---@param self ReGui.JsonContainerBox
function ContainerBoxClass.onCreate(self)
    ContainerBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(380, 240)
    self.propertyValues.containerId = -1
    self.propertyValues.dropContainerId = -1
    self.propertyValues.itemSize = sm.regui.Vector2.new(74, 74)
    self.propertyValues.containerSize = sm.regui.Vector2.new(0, 0)
    self.propertyValues.containerOffset = sm.regui.Vector2.new(0, 0)
    self.propertyValues.addScrollSlider = false
    self.propertyValues.sliderSize = sm.regui.Vector2.new(0, 0)
    self.propertyValues.sliderOffset = sm.regui.Vector2.new(0, 0)
    self.propertyValues.itemEndDragCallback = ""
    self.propertyValues.automaticTransactions = true
end

---@param self ReGui.JsonContainerBox
function ContainerBoxClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = ContainerBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    local data = {
        ContainerId = math.floor(self.containerId),

        ItemSize = {
            width = self.itemSize.x,
            height = self.itemSize.y
        },
        ContainerWidth = math.floor(self.containerSize.x),
        ContainerHeight = math.floor(self.containerSize.y),

        ContainerOffsetX = self.containerOffset.x,
        ContainerOffsetY = self.containerOffset.y,

        AddScrollSlider = self.addScrollSlider,
        AutomaticTransactions = self.automaticTransactions
    }

    if self.dropContainerId >= 0 then
        data.DropContainerIds = {
            math.floor(self.dropContainerId)
        }
    end

    if self.addScrollSlider then
        data.SliderWidth = self.sliderSize.x
        data.SliderHeight = self.sliderSize.y

        data.SliderOffsetX = self.sliderOffset.x
        data.SliderOffsetY = self.sliderOffset.y
    end

    if self.itemEndDragCallback ~= "" then
        data.ItemEndDragCallback = self.itemEndDragCallback
    end

    if layout.ContainerData == nil then
        layout.ContainerData = data
    end

    return layout
end
