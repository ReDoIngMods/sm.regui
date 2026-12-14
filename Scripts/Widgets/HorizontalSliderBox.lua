local SliderClass = sm.regui.instances.defineClass("ReGui.HorizontalSliderBox", "A handle that is dragged along a track, like the slider of the game. It picks a whole number from 1 to `sliderRange`.", "ReGui.GuiObject")

SliderClass.widgetType = "HorizontalSliderBox"
SliderClass.layoutDefaults = { NeedKey = false }

function SliderClass:onInit()
    self:defineProperty("sliderRange",       { "number" }, "How many positions the slider has.")
    self:defineProperty("sliderPosition",    { "number" }, "The position of the handle, from 1 to `sliderRange`.")
    self:defineProperty("sliderRangeLimit",  { "number" }, "The handle cannot go past this position. 0 is no limit.")
    self:defineProperty("onSliderChanged",   { "string" }, "Called with the name of the slider and its position while the handle moves.")
    self:defineProperty("onSliderReleased",  { "string" }, "Called with the name of the slider and its position when the handle is let go.")
end

function SliderClass:onCreate()
    SliderClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(300, 32)
    self.propertyValues.sliderRange = 10
    self.propertyValues.sliderPosition = 1
    self.propertyValues.sliderRangeLimit = 0
    self.propertyValues.onSliderChanged = ""
    self.propertyValues.onSliderReleased = ""
end

function SliderClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = SliderClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    layout.SliderRange = math.floor(self.sliderRange)
    layout.SliderPosition = math.floor(self.sliderPosition)

    if self.sliderRangeLimit > 0 or self.changedProperties.sliderRangeLimit then
        layout.SliderRangeLimit = math.floor(self.sliderRangeLimit)
    end

    if self.onSliderChanged ~= "" then
        layout.onSliderChanged = self.onSliderChanged
    end

    if self.onSliderReleased ~= "" then
        layout.onSliderReleased = self.onSliderReleased
    end

    return layout
end
