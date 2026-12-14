local ContainerBoxClass = sm.regui.instances.defineClass("ReGui.JsonContainerBox", "A grid of the items of a container (`sm.container`). Items are dragged between boxes, and with shift they go to the drop container.", "ReGui.GuiObject")

ContainerBoxClass.widgetType = "JsonContainerBox"
ContainerBoxClass.layoutDefaults = { NeedKey = false }

function ContainerBoxClass:onInit()
    self:defineProperty("containerId",            { "number"  }, "The id of the container to show. -1 shows none.")
    self:defineProperty("dropContainerId",        { "number"  }, "The id of the container that items go to when they are shift clicked. -1 is none.")
    self:defineProperty("itemSize",               { "Vector2" }, "The size of a slot.")
    self:defineProperty("containerSize",          { "Vector2" }, "How many slots wide and high the grid is. 0 fills the widget.")
    self:defineProperty("containerOffset",        { "Vector2" }, "Where the grid is from the top left of the widget.")
    self:defineProperty("addScrollSlider",        { "boolean" }, "Whether a slider scrolls the grid.")
    self:defineProperty("sliderSize",             { "Vector2" }, "The size of the slider.")
    self:defineProperty("sliderOffset",           { "Vector2" }, "Where the slider is from the top left of the widget.")
    self:defineProperty("itemEndDragCallback",    { "string"  }, "Called with the name of the box, the id of the container and the slot when an item is dragged out of the box.")
    self:defineProperty("automaticTransactions",  { "boolean" }, "Whether the box moves and swaps the items itself when they are dragged around.")
end

function ContainerBoxClass:onCreate()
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

function ContainerBoxClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = ContainerBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    local data = {
        ContainerId = math.floor(self.containerId),
        ItemSize = { width = self.itemSize.x, height = self.itemSize.y },
        ContainerWidth = math.floor(self.containerSize.x),
        ContainerHeight = math.floor(self.containerSize.y),
        ContainerOffsetX = self.containerOffset.x,
        ContainerOffsetY = self.containerOffset.y,
        AddScrollSlider = self.addScrollSlider,
        AutomaticTransactions = self.automaticTransactions
    }

    if self.dropContainerId >= 0 then
        data.DropContainerIds = { math.floor(self.dropContainerId) }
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

    -- A custom property called `ContainerData` replaces all of it.
    if layout.ContainerData == nil then
        layout.ContainerData = data
    end

    return layout
end
