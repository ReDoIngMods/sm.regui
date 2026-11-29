local FrameClass = sm.regui.instances.defineClass("ReGui.Frame", "A skinned widget container.", "ReGui.GuiObject")

function FrameClass:onInit()
    self:defineProperty("skin", { "string" }, "MyGUI skin used to draw the frame.")
end

function FrameClass:onCreate()
    FrameClass.super.onCreate(self)
    
    self.propertyValues.skin = "WhiteSkin"
end

function FrameClass:onRender(parentWidth, parentHeight, isRoot)
    local layout = FrameClass.super.onRender(self, parentWidth, parentHeight, isRoot)
    layout.Skin = self.skin

    return layout
end
