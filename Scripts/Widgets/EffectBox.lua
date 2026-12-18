--- Plays an effect of the game inside the widget.
--- It has one effect, called `default`. Put a list of effects in the custom property `Effects` for more.
local EffectBoxClass = sm.regui.instances.defineInstanceClass("ReGui.EffectBox", "ReGui.GuiObject")
EffectBoxClass.widgetType = "EffectBox"
EffectBoxClass.layoutDefaults = {
    NeedMouse = false,
    NeedKey = false
}

---@property effectName    The effect to play, like `Gui - UpgradeIcon`.
---@property playState     What the effect does: Stopped, Auto playing, Auto play off or Auto play once.
---@property resetPlayOnce Whether an effect that is `Auto play once` may play once more.
---@property effectOffset  Where the effect is from the top left of the widget.
---@property cropEffect    Whether the effect is cut off at the edge of the widget.
---@property inEffectLayer Whether the effect is drawn in the layer of the effects.
function EffectBoxClass:onInit()
    self:defineProperty("effectName",    { "string"  })
    self:defineProperty("playState",     { "string"  })
    self:defineProperty("resetPlayOnce", { "boolean" })
    self:defineProperty("effectOffset",  { "Vector2" })
    self:defineProperty("cropEffect",    { "boolean" })
    self:defineProperty("inEffectLayer", { "boolean" })
end

---@param self ReGui.EffectBox
function EffectBoxClass.onCreate(self)
    EffectBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 100)
    self.propertyValues.effectName = ""
    self.propertyValues.playState = "Auto playing"
    self.propertyValues.resetPlayOnce = false
    self.propertyValues.effectOffset = sm.regui.Vector2.new(0, 0)
    self.propertyValues.cropEffect = true
    self.propertyValues.inEffectLayer = false
end

---@param self ReGui.EffectBox
function EffectBoxClass.onRender(self, parentWidth, parentHeight, isRoot)
    local layout = EffectBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = "EffectBox"
    layout.CropEffect = self.cropEffect
    layout.InEffectLayer = self.inEffectLayer

    if layout.Effects == nil and self.effectName ~= "" then
        layout.Effects = {
            {
                Name = "default",
                EffectName = self.effectName,
                PlayState = self.playState,
                ResetPlayOnce = self.resetPlayOnce,
                Offset = {
                    x = self.effectOffset.x,
                    y = self.effectOffset.y
                }
            }
        }
    end

    return layout
end
