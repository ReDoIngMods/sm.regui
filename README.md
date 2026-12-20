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
    - [x] ImageBox (the base of Image and VideoWidget, inherits: `GuiObject`)
    - [x] Image (inherits: `ImageBox`)
    - [x] EditBox (inherits: `Label`)
    - [x] ProgressBar (inherits: `GuiObject`)
    - [x] ScrollView (inherits: `GuiObject`)
    - [x] HyperTextLine (inherits: `Label`)
    - [x] HyperTextBox (inherits: `Label`)
    - [x] Window (inherits: `Label`)
    - [x] EffectBox, PreviewBox, JsonContainerBox, HorizontalSliderBox (the game's own widgets, inherit: `GuiObject`)

- [ ] Advanced Widgets
    - [x] VideoWidget (inherits: `ImageBox`): plays `.revideo` folders made by the ReGui Editor (`File > Convert Video`), with a soundtrack, seeking, speed, pitch and loop
    - [ ] RichTextBox* (inherits: `TextBox`)
    - [ ] RichEditBox* (inherits: `EditBox`)
    - [ ] TextEditorBox (inherits: `EditBox`)

- [x] UI Components
    - [x] UIAspectRatioConstraint
    - [x] UISizeConstraint
    - [x] UIFlexItem
    - [x] UIGridLayout
    - [x] UIListLayout
    - [x] UIPageLayout
    - [x] UITableLayout*
    - [x] UIPadding
    - [x] UIMargin

- [x] Layout System
    - [x] Create a compact version of .regui to save space
    - [x] Implement loading .regui files
    - [x] Implement saving .regui files
    - [x] Implement loading/saving raw JsonGui files

- [x] Addons and tooling
    - [x] Widget databases (`.widgetdb` and `.widgetset`) so mods can add their own widgets
    - [x] Widget and property descriptions written as doc comments, generated into JSON and the LuaLS meta files
    - [x] Library passes LuaLS diagnostics without suppressing them in the workspace settings
    - [x] Number properties can have a range (`setPropertyRange`), which the editor shows as a slider
    - [x] Methods made with `defineMethod` can document their parameters in the meta file
