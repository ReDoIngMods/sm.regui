<img src="preview.jpg" alt="preview" width="100%" />


<h1 align="center">
    <code>SM.REGUI</code> | Remaking MyGui in MyGui, while being better
</h1>

sm.regui (or simply just call it *ReGui*) is a GUI library built on top of JsonGui from Scrap Mechanic, designed to make it stupidly easy to make quality GUIs for your mods. Originally made on-top of the outdated system of GuiInterface's via a unintended workaround, now is built with JsonGui's.

## TODO

> [!NOTE]
> Anything marked with a star (`*`) means it may be scrapped!

> [!IMPORTANT]
> There may be more to than what's listed here, but this is the main list of things that need to be done.

- [x] Implement widget system
    - [x] Implement renderer
    - [x] Implement being able to create widget types out of pure code
    - [x] Inheritance system for widgets

- [x] Basic Widgets
    - [x] Frame
    - [x] Label (inherits: `GuiObject`)
    - [x] Button (inherits: `Label`)
    - [x] Image (inherits: `GuiObject`)
    - [x] EditBox (inherits: `Label`)
    - [x] ProgressBar (inherits: `GuiObject`)
    - [x] ScrollView (inherits: `GuiObject`)
    - [x] HyperTextLine (inherits: `Label`)
    - [x] HyperTextBox (inherits: `Label`)
    - [x] Window (inherits: `Label`)
    - [x] EffectBox, PreviewBox, JsonContainerBox, HorizontalSliderBox (the game's own widgets, inherit: `GuiObject`)

- [ ] Advanced Widgets
    - [ ] VideoWidget (inherits: `Widget`)
    - [ ] RichTextBox* (inherits: `TextBox`)
    - [ ] RichEditBox* (inherits: `RichTextBox`)
    - [ ] TextEditorBox (inherits: `EditBox`)

- [ ] UI Components
    - [ ] UIAspectRatioConstraint
    - [ ] UISizeConstraint
    - [ ] UIFlexItem
    - [ ] UIGridLayout
    - [ ] UIListLayout
    - [ ] UIPageLayout
    - [ ] UITableLayout*
    - [ ] UIPadding
    - [ ] UIMargin

- [x] Layout System
    - [x] Create a compact version of .relayout to save space
    - [x] Implement loading .relayout files
    - [x] Implement saving .relayout files
    - [x] Implement loading/saving raw JsonGui files

- [ ] Custom Gui rendering pipelines.
    - [x] 3D Renderer (basic, on the GPU: boxes and the models of parts, no animation or skeletons)
    - [ ] 2D Renderer
