local EffectBoxClass = sm.regui.instances.defineClass("ReGui.EffectBox", "Plays an effect of the game inside the widget.\nIt has one effect, called `default`. Put a list of effects in the custom property `Effects` for more.", "ReGui.GuiObject")

EffectBoxClass.widgetType = "EffectBox"
EffectBoxClass.layoutDefaults = { NeedMouse = false, NeedKey = false }

local PLAY_STATES = "Stopped, Auto playing, Auto play off or Auto play once"

function EffectBoxClass:onInit()
    self:defineProperty("effectName",    { "string"  }, "The effect to play, like `Gui - UpgradeIcon`.")
    self:defineProperty("playState",     { "string"  }, "What the effect does: " .. PLAY_STATES .. ".")
    self:defineProperty("resetPlayOnce", { "boolean" }, "Whether an effect that is `Auto play once` may play once more.")
    self:defineProperty("effectOffset",  { "Vector2" }, "Where the effect is from the top left of the widget.")
    self:defineProperty("cropEffect",    { "boolean" }, "Whether the effect is cut off at the edge of the widget.")
    self:defineProperty("inEffectLayer", { "boolean" }, "Whether the effect is drawn in the layer of the effects.")
end

function EffectBoxClass:onCreate()
    EffectBoxClass.super.onCreate(self)

    self.propertyValues.size = sm.regui.UDim2.fromOffset(100, 100)
    self.propertyValues.effectName = ""
    self.propertyValues.playState = "Auto playing"
    self.propertyValues.resetPlayOnce = false
    self.propertyValues.effectOffset = sm.regui.Vector2.new(0, 0)
    self.propertyValues.cropEffect = true
    self.propertyValues.inEffectLayer = false
end

function EffectBoxClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = EffectBoxClass.super.onRender(self, parentWidth, parentHeight, isRoot)

    layout.Skin = "EffectBox"
    layout.CropEffect = self.cropEffect
    layout.InEffectLayer = self.inEffectLayer

    -- A list in the custom property `Effects` is used as it is.
    if layout.Effects == nil and self.effectName ~= "" then
        layout.Effects = { {
            Name = "default",
            EffectName = self.effectName,
            PlayState = self.playState,
            ResetPlayOnce = self.resetPlayOnce,
            Offset = { x = self.effectOffset.x, y = self.effectOffset.y }
        } }
    end

    return layout
end
