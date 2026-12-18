--- A handle that is dragged along a track, like the slider of the game. It picks a whole number from 1 to `sliderRange`.
local SliderClass = sm.regui.instances.defineInstanceClass("ReGui.HorizontalSliderBox", "ReGui.GuiObject")
SliderClass.widgetType = "HorizontalSliderBox"
SliderClass.layoutDefaults = {
    NeedKey = false
}

---@property sliderRange      How many positions the slider has.
---@property sliderPosition   The position of the handle, from 1 to `sliderRange`.
---@property sliderRangeLimit The handle cannot go past this position. 0 is no limit.
---@property onSliderChanged  Called with the name of the slider and its position while the handle moves.
---@property onSliderReleased Called with the name of the slider and its position when the handle is let go.
function SliderClass:onInit()
    self:defineProperty("sliderRange",       { "number" })
    self:defineProperty("sliderPosition",    { "number" })
    self:defineProperty("sliderRangeLimit",  { "number" })
    self:defineProperty("onSliderChanged",   { "string" })
    self:defineProperty("onSliderReleased",  { "string" })
end

---@param self ReGui.HorizontalSliderBox
function SliderClass.onCreate(self)
    SliderClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(300, 32)
    self.propertyValues.sliderRange = 10
    self.propertyValues.sliderPosition = 1
    self.propertyValues.sliderRangeLimit = 0
    self.propertyValues.onSliderChanged = ""
    self.propertyValues.onSliderReleased = ""
end

---@param self ReGui.HorizontalSliderBox
function SliderClass.onRender(self, parentWidth, parentHeight, isRoot)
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
