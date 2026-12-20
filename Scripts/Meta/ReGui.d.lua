---@meta
---@diagnostic disable

-- NAMESPACE --
-- Everything reachable from `sm.regui`.

---ReGui is a GUI library built on top of JsonGui. Everything it offers lives in `sm.regui`.
---@class ReGui
---@field UDim ReGui.UDim Creates `ReGui.UDim` values, with `sm.regui.UDim.new`.
---@field UDim2 ReGui.UDim2 Creates `ReGui.UDim2` values, with `sm.regui.UDim2.new`, `fromScale` and `fromOffset`.
---@field Vector2 ReGui.Vector2 Creates `ReGui.Vector2` values, with `sm.regui.Vector2.new`.
---@field docs ReGui.Docs Reads the descriptions of the library from language files.
---@field instances ReGui.Instances Defines, creates and renders instance classes.
---@field meta ReGui.Meta Describes the types and functions of an addon, and makes the meta file for the language server.
---@field widgetDatabase ReGui.WidgetDatabase Reads the widget databases of mods.
local ReGui = {}

---Like the global `type`, but returns the class name of an instance or an instance class instead of `"table"`.
---@param v any
---@return type
function ReGui.type(v) end

---Like the global `enumType`, but understands the tables ReGui creates.
---@param object any
---@return integer
function ReGui.enumType(object) end

---Writes a colour the way a JsonGui layout wants it: four numbers from 0 to 1, like `"1 0.5 0 1"`.
---@param color Color The colour.
---@return string
function ReGui.getGuiColor(color) end

---Returns the size of the window in 720 coords, like `sm.jsonGui.getViewSize`, but without rounding.
---@return number, number
function ReGui.getViewSize() end

---Loads what the running mod lists in `ReGui/Widgets/Database/widgets.widgetdb`: its types and widget classes, and the descriptions in `ReGui/Language/English/Descriptions.json`. Call it once from the scripts of an addon, after ReGui is loaded.
---The ReGui Editor does it by itself for every addon. A mod without a database loads nothing, and a second call does nothing.
function ReGui.loadWidgetDatabase() end

---Creates a root interface that owns a JsonGui. Shorthand for `sm.regui.instances.createInstance("ReGui.ReGuiInterface")`.
---@return ReGui.ReGuiInterface
function ReGui.createGui() end

---Builds a root interface from the content of a `.regui` file (`version` and `data`). Call `render` on it to draw it.
---Throws if the layout is not a version 3 layout, or has a widget with an unknown type or property.
---@param layout table The content of a `.regui` file.
---@param source string What the layout came from, for the messages.
---@return ReGui.ReGuiInterface
function ReGui.createGuiFromLayoutData(layout, source) end

---Reads a `.regui` file into a root interface that holds its widgets. Call `render` on it to draw it.
---Throws if the file cannot be read, is not a version 3 layout, or has a widget with an unknown type or property.
---@param path string The path of the file, like `$CONTENT_DATA/Gui/test.regui`.
---@return ReGui.ReGuiInterface
function ReGui.createGuiFromLayout(path) end

---Moves the videos on and draws the ones whose picture changed. The editor and the library's tool call it every frame; call it yourself when the library's tool is not part of the running game.
---@param deltaTime number Seconds since the last call.
function ReGui.update(deltaTime) end

sm.regui = ReGui

---What an addon needs to describe its own types and functions. The functions of `sm.regui.metaGenerator` that do the work are not part of the API.
---@class ReGui.Meta
local meta = {}

---Describes a table of the addon, and checks the table against the description. A table in `sm.regui` is taken out again when the addon is turned off.
---@param tbl table The table that is described.
---@param definition table The description: `name`, and optionally `fields`, `functions`, `namespace`, `variable` and `assignTo`.
function meta.defineType(tbl, definition) end

---Adds a function to a table that was described with `defineType`, and checks calls against it.
---@param tbl table The table that was described.
---@param definition table The function: `name`, and optionally `parameters`, `returnType`, `static` and `overloads`.
function meta.defineFunction(tbl, definition) end

---Makes the text of the meta file for the language server: ReGui and every addon that is loaded.
---@return string
function meta.generateMeta() end

---Defines instance classes and creates instances of them.
---@class ReGui.Instances
local instances = {}

---Defines a new instance class.
---Once ReGui is loaded, the namespace `ReGui` is reserved, unless `REGUI_CONFIGURATION_DEBUG` is set.
---Throws if `name` is not in the format `Namespace.ClassName` or if `baseTypeName` names an unknown class.
---@param name string The type name, in the format `Namespace.ClassName`.
---@param baseTypeName? string The type name of the class to inherit from.
---@return InstanceClass
function instances.defineInstanceClass(name, baseTypeName) end

---Creates an instance, without a parent. Throws if the class is unknown or cannot be created.
---@param typeName? string Defaults to `ReGui.Frame`.
---@return ReGui.Instance
function instances.createInstance(typeName) end

---Returns an instance class. Throws if the class is unknown.
---@param typeName string
---@return InstanceClass
function instances.getInstanceClass(typeName) end

---Returns a copy of the table of all instance classes, by type name.
---@return table<string, InstanceClass>
function instances.getInstanceClasses() end

---Descriptions of the types, functions and properties of ReGui, which live in language files instead of in the code.
---@class ReGui.Docs
local docs = {}

---Adds a JSON file of descriptions, like the generated `ReGui/Language/English/Descriptions.json`: `{ "MyAddon.MyWidget": { "description": "...", "members": { "memberName": "..." } } }`. Make it with `generate`. Read when the meta file or the editor needs descriptions.
---@param path string The path of the file, like `$CONTENT_DATA/ReGui/Language/English/MyAddon.json`.
function docs.addFile(path) end

---Returns the description of a type, of one of its members, or of a parameter of a member; nil, with a warning in the log, when no file has it.
---@param owner string The type name, like `ReGui.Frame`.
---@param member? string The property, field or function. Without it the description of the type is returned.
---@param parameter? string The parameter of the member.
---@return string|nil
function docs.get(owner, member, parameter) end

---Writes the descriptions that the doc comments in Lua files hold to a JSON file, for `addFile`. Only works in the editor.
---A comment above a definition describes it: `---Text` above `defineInstanceClass`, `defineProperty`, `defineType` and the entries of its lists, with `---@arg name Text` for a parameter.
---A class can list its properties in one block above `onInit`: `---@property name Text`.
---Where no definition follows, `---@owner Type` and `---@member name` say what a comment describes.
---@param sources? string[] The paths of the Lua files to read. Defaults to the files of ReGui.
---@param output? string The path of the JSON file to write. Defaults to the file of ReGui.
function docs.generate(sources, output) end

---The widget databases of mods: `ReGui/Widgets/Database/widgets.widgetdb` lists widget sets, and each set lists the scripts of its types and widget classes.
---@class ReGui.WidgetDatabase
local widgetDatabase = {}

---Lists every Lua file a mod has in its database, types first, with the file of its descriptions. Use it to make the descriptions with `docs.generate`.
---@param content string The mod, like `$CONTENT_<id of the mod>`.
---@return string[], string|nil
function widgetDatabase.getSourceFiles(content) end

-- USERDATA --
-- The types that the namespace creates and returns.

---A relative scale and absolute pixel offset.
---@class ReGui.UDim
---@field scale number
---@field offset number
---@operator add(ReGui.UDim|number): ReGui.UDim
---@operator sub(ReGui.UDim|number): ReGui.UDim
---@operator mul(ReGui.UDim|number): ReGui.UDim
---@operator div(ReGui.UDim|number): ReGui.UDim
---@operator mod(ReGui.UDim|number): ReGui.UDim
---@operator pow(ReGui.UDim|number): ReGui.UDim
---@operator unm: ReGui.UDim
---@operator eq(ReGui.UDim): boolean
---@operator lt(ReGui.UDim): boolean
---@operator le(ReGui.UDim): boolean
local UDim = {}

---@param scale? number
---@param offset? number
---@return ReGui.UDim
function UDim.new(scale, offset) end

---@param goal ReGui.UDim
---@param alpha number
---@return ReGui.UDim
function UDim:lerp(goal, alpha) end

---@param referenceSize number
---@return number
function UDim:resolve(referenceSize) end

---A pair of UDim values for the horizontal and vertical axes.
---@class ReGui.UDim2
---@field x ReGui.UDim
---@field y ReGui.UDim
---@operator add(ReGui.UDim2|number): ReGui.UDim2
---@operator sub(ReGui.UDim2|number): ReGui.UDim2
---@operator mul(ReGui.UDim2|number): ReGui.UDim2
---@operator div(ReGui.UDim2|number): ReGui.UDim2
---@operator mod(ReGui.UDim2|number): ReGui.UDim2
---@operator pow(ReGui.UDim2|number): ReGui.UDim2
---@operator unm: ReGui.UDim2
---@operator eq(ReGui.UDim2): boolean
---@operator lt(ReGui.UDim2): boolean
---@operator le(ReGui.UDim2): boolean
local UDim2 = {}

---@overload fun(x: ReGui.UDim, y: ReGui.UDim): ReGui.UDim2
---@param xScale? number
---@param xOffset? number
---@param yScale? number
---@param yOffset? number
---@return ReGui.UDim2
function UDim2.new(xScale, xOffset, yScale, yOffset) end

---@param xScale? number
---@param yScale? number
---@return ReGui.UDim2
function UDim2.fromScale(xScale, yScale) end

---@param xOffset? number
---@param yOffset? number
---@return ReGui.UDim2
function UDim2.fromOffset(xOffset, yOffset) end

---@param goal ReGui.UDim2
---@param alpha number
---@return ReGui.UDim2
function UDim2:lerp(goal, alpha) end

---Returns the resolved horizontal and vertical size in pixels.
---@overload fun(screenSize: ReGui.Vector2): number, number
---@param screenWidth number
---@param screenHeight number
---@return number, number
function UDim2:resolve(screenWidth, screenHeight) end

---A pair of numbers for 2D values, such as an anchor point.
---@class ReGui.Vector2
---@field x number
---@field y number
---@operator add(ReGui.Vector2|number): ReGui.Vector2
---@operator sub(ReGui.Vector2|number): ReGui.Vector2
---@operator mul(ReGui.Vector2|number): ReGui.Vector2
---@operator div(ReGui.Vector2|number): ReGui.Vector2
---@operator mod(ReGui.Vector2|number): ReGui.Vector2
---@operator pow(ReGui.Vector2|number): ReGui.Vector2
---@operator unm: ReGui.Vector2
---@operator eq(ReGui.Vector2): boolean
local Vector2 = {}

---@param x? number
---@param y? number
---@return ReGui.Vector2
function Vector2.new(x, y) end

---@param goal ReGui.Vector2
---@param alpha number
---@return ReGui.Vector2
function Vector2:lerp(goal, alpha) end

---Describes a type of instance: its properties, parent class and hooks.
---@class InstanceClass
---@field super InstanceClass|nil The class this class inherits from, for calling its hooks. Nil for a root class.
---@field layoutDefaults table|nil The layout values that every instance of the class starts with, like `NeedMouse`. Only the table of the class itself is used, not the one of its base class.
---@field typename string The type name of the class, like `ReGui.Label`.
---@field baseClass InstanceClass|nil The class this class inherits from. Nil for a root class. Read it with `getBaseClass`.
---@field propertyDefinitions table<string, table> The properties that the class defines itself, not the ones of its base classes, by name.
---@field modId string The id of the mod that defined the class.
---@field creatable boolean Whether the user can create instances of the class. Read it with `isCreatable`.
---@field parentable boolean Whether instances of the class can be given a parent. Read it with `isParentable`.
---@field childrenAllowed boolean Whether instances of the class can have children. Read it with `areChildrenAllowed`.
---@field customPropertiesAllowed boolean Whether instances of the class can have custom properties. Read it with `areCustomPropertiesAllowed`.
---@field widgetType string|nil The JsonGui widget type that the class renders as, like `TextBox`. A class without one renders as a `Widget`.
---@field isComponent boolean|nil Whether the class is a UI component: a widget without a picture of its own, which changes how its parent lays out or sizes widgets.
---@field uniqueKind string|nil Components of the same kind cannot share a parent.
---@field layoutKind boolean|nil Set by a component that places the children of its parent. A parent has one such component.
---@field resolveOrder number|nil The order in which the components of a widget resolve its size, lowest first.
---@field canBeChildOf fun(instance: ReGui.Instance, parent: ReGui.Instance): boolean, string|nil Checks whether an instance of the class may get this parent. Returns false and the reason if not.
---@field onResolveSize fun(self: ReGui.Instance, width: number, height: number): number, number Changes the size of the widget that the component belongs to, after its own size has been resolved. `self` is the component.
---@field onGetMargin fun(self: ReGui.Instance, containerWidth: number, containerHeight: number): number, number, number, number The space the widget keeps clear around itself. `self` is the component.
---@field onGetPadding fun(self: ReGui.Instance, width: number, height: number): number, number, number, number The space the widget keeps clear inside itself, around its children. `self` is the component.
---@field onPlaceChildren fun(self: ReGui.Instance, items: ReGui.Instance[], originX: number, originY: number, width: number, height: number, placements: table<ReGui.Instance, table>) Positions the drawn children of the widget, by filling `placements[child]`. `self` is the component.
local InstanceClass = {}

---The type name of the class.
---@return string
function InstanceClass:getType() end

---The numeric type id of the class.
---@return number
function InstanceClass:getTypeId() end

---The class this class inherits from, or nil for a root class.
---@return InstanceClass|nil
function InstanceClass:getBaseClass() end

---The name the editor shows for the class. Defaults to the class name in words, like `Gui Object` for `ReGui.GuiObject`.
---@return string
function InstanceClass:getDisplayName() end

---Sets the name the editor shows for the class.
---@param displayName string
function InstanceClass:setDisplayName(displayName) end

---The category the editor lists the class under, or nil before the widget set that has the class gave it one. Derived classes do not inherit it.
---@return string|nil
function InstanceClass:getCategory() end

---Sets the category the editor lists the class under. A class that does not set one is listed under the name of the widget set that has its script. In the Toolbox an addon's category shows as `<addon name> - <category>`.
---@param category string
function InstanceClass:setCategory(category) end

---Whether instances of this class can be given a parent. A derived class inherits it from its base class.
---@return boolean
function InstanceClass:isParentable() end

---Sets whether instances of this class can be given a parent.
---@param parentable boolean
function InstanceClass:setParentable(parentable) end

---Whether the user can create instances of this class. Defaults to true and is not inherited, so a base class can be abstract.
---@return boolean
function InstanceClass:isCreatable() end

---A class that is not creatable has no `createX` shorthand, and `create` and `createWidget` throw for it.
---@param creatable boolean
function InstanceClass:setCreatable(creatable) end

---Whether instances of this class can have children. A derived class inherits it from its base class. Defaults to true.
---@return boolean
function InstanceClass:areChildrenAllowed() end

---Sets whether instances of this class can have children, such as a UI component that has none.
---@param allowed boolean
function InstanceClass:setChildrenAllowed(allowed) end

---Limits a string property to a list of values: the editor shows a drop-down, and setting any other value throws.
---@param name string
---@param options string[]
function InstanceClass:setPropertyOptions(name, options) end

---Lets the editor pick the value of a string property from files: a button next to the text field, and a drop target. `kind` says what is picked; the editor knows "video" (a `.revideo` folder, or a video file that it converts first).
---@param name string
---@param kind string
function InstanceClass:setPropertyPicker(name, kind) end

---Gives a number property a range: the editor shows a slider next to the number field. A value outside the range can still be typed and set.
---The maximum can be the name of another number property of the class: the slider then goes up to that property's value on each widget.
---@param name string
---@param minimum number
---@param maximum number|string
function InstanceClass:setPropertyRange(name, minimum, maximum) end

---Whether instances of this class can have custom properties. A derived class inherits it from its base class. Defaults to true.
---@return boolean
function InstanceClass:areCustomPropertiesAllowed() end

---Sets whether instances of this class can have custom properties, see `setCustomProperty`.
---@param allowed boolean
function InstanceClass:setCustomPropertiesAllowed(allowed) end

---Renders an instance as a layout. `self` is the instance.
---A derived class defines its own, and calls its base class's first: `BaseClass.onRender(self, parentWidth, parentHeight, isRoot)`.
---@param self ReGui.Instance
---@param parentWidth number
---@param parentHeight number
---@param isRoot boolean
---@return table
function InstanceClass.onRender(self, parentWidth, parentHeight, isRoot) end

---Called with the new instance by `createInstance`. `self` is the instance.
---A derived class defines its own to set defaults, and calls its base class's first: `BaseClass.onCreate(self)`.
---@param self ReGui.Instance
function InstanceClass.onCreate(self) end

---Called once for the class, before an instance of it is created or the meta file is generated. `self` is the class.
---A derived class defines its own to define its properties and set its flags. Its ancestors run first.
function InstanceClass:onInit() end

---Adds a property with a getter and a setter. Throws if the name is used by every instance,
---or if an ancestor class already defines a property with this name.
---@param name string
---@param types string[] The type names a value may have.
---@param displayName? string The name the editor shows. Defaults to the name in words, like `Anchor Point` for `anchorPoint`.
function InstanceClass:defineProperty(name, types, displayName) end

---Documents a raw field that the class stores on its instances, in the meta file.
---@param name string
---@param typeName string
function InstanceClass:defineField(name, typeName) end

---Adds a function that every instance of the class has. Its first argument is the instance.
---@param name string
---@param func function
---@param returnType? string The EmmyLua type the function returns.
---@param parameters? string[][] The parameters after the instance, as `{ name, type }` pairs, for the meta file: `{ { "seconds", "number" } }`. A name ending in `?` is optional.
function InstanceClass:defineMethod(name, func, returnType, parameters) end

---Creates an instance, without a parent, and calls `onCreate` on it.
---@return ReGui.Instance
function InstanceClass:createInstance() end

---Creates an instance of any instance class, without a parent. Throws if the class is unknown or cannot be created.
---@param typeName? string Defaults to `ReGui.Frame`.
---@return ReGui.Instance
function InstanceClass:createWidget(typeName) end

---Returns the text of an EmmyLua meta file for this class.
---@return string
function InstanceClass:generateMeta() end

-- INSTANCES --
-- Instances, instance classes and every class that is defined, widgets included.

---Base type of every instance. Instances form a tree through `parent`.
---@class ReGui.Instance
---@field name string The name of the instance.
---@field parent ReGui.Instance|nil The parent of the instance.
---@field instanceClass InstanceClass The class this instance was created from.
---@field propertyValues table<string, any> The raw property values.
---@field customProperties table<string, any> The raw custom properties.
---@field childList ReGui.Instance[] The raw list of children.
---@field changedProperties table<string, boolean> The names of the properties that were set with their setters, each as `true`.
---@field layoutPlacement table|nil Where the layout of the parent placed the instance, with `x`, `y`, `width`, `height` and `visible`. The instance clears it when it renders.
---@field isDestroyed boolean Whether the instance is destroyed.
---@field uniqueId Uuid Identifies the instance, for the editor. Never changes and is not shared with a clone.
local ReGui_Instance = {}

---@return string
function ReGui_Instance:getName() end

---@param value string
function ReGui_Instance:setName(value) end

---@return ReGui.Instance|nil
function ReGui_Instance:getParent() end

---Throws if the instance or the new parent is destroyed, if the class is not parentable,
--- or if the parent is the instance itself or one of its descendants.
---@param value ReGui.Instance|nil
function ReGui_Instance:setParent(value) end

---Destroys every child.
function ReGui_Instance:clearAllChildren() end

---Copies the instance and its descendants. Properties that refer to an instance inside the copied tree refer to its copy.
---@return ReGui.Instance
function ReGui_Instance:clone() end

---Creates a child of any instance class. Throws if the instance is destroyed, or if the class is unknown or cannot be created.
---@param typeName? string Defaults to `ReGui.Frame`.
---@return ReGui.Instance
function ReGui_Instance:createWidget(typeName) end

---Destroys the children, removes the parent and closes the gui if there is one.
function ReGui_Instance:destroy() end

---Returns the closest ancestor with this name.
---@param name string
---@return ReGui.Instance|nil
function ReGui_Instance:findFirstAncestor(name) end

---Returns the first child with this name. Searches every descendant if `recursive` is true.
---@param name string
---@param recursive? boolean
---@return ReGui.Instance|nil
function ReGui_Instance:findFirstChild(name, recursive) end

---Matches the exact class name, not the classes that inherit from it.
---@param typeName string
---@param recursive? boolean
---@return ReGui.Instance|nil
function ReGui_Instance:findFirstChildOfType(typeName, recursive) end

---Returns a copy of the list of children.
---@return ReGui.Instance[]
function ReGui_Instance:getChildren() end

---Returns a custom property, or nil if it is not set.
---Throws if the class does not allow custom properties.
---@param name string
---@return any
function ReGui_Instance:getCustomProperty(name) end

---Returns every descendant, depth first.
---@return ReGui.Instance[]
function ReGui_Instance:getDescendants() end

---Returns the names of the ancestors and the instance, joined by dots.
---@return string
function ReGui_Instance:getFullName() end

---Whether the instance's class is `typeName` or inherits from it.
---@param typeName string
---@return boolean
function ReGui_Instance:isA(typeName) end

---Whether the instance is above `descendant` in the tree.
---@param descendant ReGui.Instance
---@return boolean
function ReGui_Instance:isAncestorOf(descendant) end

---Whether the instance is below `ancestor` in the tree.
---@param ancestor ReGui.Instance
---@return boolean
function ReGui_Instance:isDescendantOf(ancestor) end

---Renders the instance and its descendants as a JsonGui layout, and draws it if the instance has a gui.
---Throws if the instance is destroyed.
---@param force? boolean Apply every property again, even where the layout did not change. False when left out.
---@return table
function ReGui_Instance:render(force) end

---Sets a property that is written into the layout as it is, for what the instance has no property of its own for.
---A property that the layout already has is not replaced. A nil value removes the custom property.
---Throws if the class does not allow custom properties.
---@param name string
---@param value any
function ReGui_Instance:setCustomProperty(name, value) end

---@class ReGui.Instance
local InstanceShorthands = {}

---@return ReGui.Button
function InstanceShorthands:createButton() end

---@return ReGui.EditBox
function InstanceShorthands:createEditBox() end

---@return ReGui.EffectBox
function InstanceShorthands:createEffectBox() end

---@return ReGui.Frame
function InstanceShorthands:createFrame() end

---@return ReGui.HorizontalSliderBox
function InstanceShorthands:createHorizontalSliderBox() end

---@return ReGui.HyperTextBox
function InstanceShorthands:createHyperTextBox() end

---@return ReGui.HyperTextLine
function InstanceShorthands:createHyperTextLine() end

---@return ReGui.Image
function InstanceShorthands:createImage() end

---@return ReGui.JsonContainerBox
function InstanceShorthands:createJsonContainerBox() end

---@return ReGui.Label
function InstanceShorthands:createLabel() end

---@return ReGui.PreviewBox
function InstanceShorthands:createPreviewBox() end

---@return ReGui.ProgressBar
function InstanceShorthands:createProgressBar() end

---@return ReGui.ScrollView
function InstanceShorthands:createScrollView() end

---@return ReGui.UIAspectRatioConstraint
function InstanceShorthands:createUIAspectRatioConstraint() end

---@return ReGui.UIFlexItem
function InstanceShorthands:createUIFlexItem() end

---@return ReGui.UIGridLayout
function InstanceShorthands:createUIGridLayout() end

---@return ReGui.UIListLayout
function InstanceShorthands:createUIListLayout() end

---@return ReGui.UIMargin
function InstanceShorthands:createUIMargin() end

---@return ReGui.UIPadding
function InstanceShorthands:createUIPadding() end

---@return ReGui.UIPageLayout
function InstanceShorthands:createUIPageLayout() end

---@return ReGui.UISizeConstraint
function InstanceShorthands:createUISizeConstraint() end

---@return ReGui.UITableLayout
function InstanceShorthands:createUITableLayout() end

---@return ReGui.VideoWidget
function InstanceShorthands:createVideoWidget() end

---@return ReGui.Window
function InstanceShorthands:createWindow() end

---@class InstanceClass
local InstanceClassShorthands = {}

---@return ReGui.Button
function InstanceClassShorthands:createButton() end

---@return ReGui.EditBox
function InstanceClassShorthands:createEditBox() end

---@return ReGui.EffectBox
function InstanceClassShorthands:createEffectBox() end

---@return ReGui.Frame
function InstanceClassShorthands:createFrame() end

---@return ReGui.HorizontalSliderBox
function InstanceClassShorthands:createHorizontalSliderBox() end

---@return ReGui.HyperTextBox
function InstanceClassShorthands:createHyperTextBox() end

---@return ReGui.HyperTextLine
function InstanceClassShorthands:createHyperTextLine() end

---@return ReGui.Image
function InstanceClassShorthands:createImage() end

---@return ReGui.JsonContainerBox
function InstanceClassShorthands:createJsonContainerBox() end

---@return ReGui.Label
function InstanceClassShorthands:createLabel() end

---@return ReGui.PreviewBox
function InstanceClassShorthands:createPreviewBox() end

---@return ReGui.ProgressBar
function InstanceClassShorthands:createProgressBar() end

---@return ReGui.ReGuiInterface
function InstanceClassShorthands:createReGuiInterface() end

---@return ReGui.ScrollView
function InstanceClassShorthands:createScrollView() end

---@return ReGui.UIAspectRatioConstraint
function InstanceClassShorthands:createUIAspectRatioConstraint() end

---@return ReGui.UIFlexItem
function InstanceClassShorthands:createUIFlexItem() end

---@return ReGui.UIGridLayout
function InstanceClassShorthands:createUIGridLayout() end

---@return ReGui.UIListLayout
function InstanceClassShorthands:createUIListLayout() end

---@return ReGui.UIMargin
function InstanceClassShorthands:createUIMargin() end

---@return ReGui.UIPadding
function InstanceClassShorthands:createUIPadding() end

---@return ReGui.UIPageLayout
function InstanceClassShorthands:createUIPageLayout() end

---@return ReGui.UISizeConstraint
function InstanceClassShorthands:createUISizeConstraint() end

---@return ReGui.UITableLayout
function InstanceClassShorthands:createUITableLayout() end

---@return ReGui.VideoWidget
function InstanceClassShorthands:createVideoWidget() end

---@return ReGui.Window
function InstanceClassShorthands:createWindow() end

---A widget that can be clicked, with a caption.
---@class ReGui.Button : ReGui.Label
---@field onClick string Called with the name of the button when it is clicked.
---@field onDrag string Called with the name of the button and the position of the mouse while the button is dragged.
---@field onMouseWheel string Called with the name of the button and the scroll amount when the wheel turns over the button.
---@field onPressed string Called with the name of the button and the position of the mouse when the button is pressed.
---@field onReleased string Called with the name of the button and the position of the mouse when the button is released.
---@field selected boolean Whether the button is shown as selected.
local ReGui_Button = {}

---@return string
function ReGui_Button:getOnClick() end

---@param value string
function ReGui_Button:setOnClick(value) end

---@return string
function ReGui_Button:getOnDrag() end

---@param value string
function ReGui_Button:setOnDrag(value) end

---@return string
function ReGui_Button:getOnMouseWheel() end

---@param value string
function ReGui_Button:setOnMouseWheel(value) end

---@return string
function ReGui_Button:getOnPressed() end

---@param value string
function ReGui_Button:setOnPressed(value) end

---@return string
function ReGui_Button:getOnReleased() end

---@param value string
function ReGui_Button:setOnReleased(value) end

---@return boolean
function ReGui_Button:getSelected() end

---@param value boolean
function ReGui_Button:setSelected(value) end

---A box of text that can be typed in, or a block of text that wraps.
---@class ReGui.EditBox : ReGui.Label
---@field heightFromText boolean Whether the height follows the wrapped text, instead of `size`.
---@field maxTextLength integer The most characters the text can have; 0 for no limit.
---@field multiLine boolean Whether the text can have several lines.
---@field onTextEdit string Called with the name of the box and its text when the text changes.
---@field onTextEnter string Called with the name of the box and its text when Enter is pressed.
---@field password boolean Whether the text is shown as stars.
---@field readOnly boolean Whether the text can be selected but not changed.
---@field static boolean Whether the box is plain text that cannot be selected, and sends no events.
---@field wordWrap boolean Whether long lines wrap.
local ReGui_EditBox = {}

---@return boolean
function ReGui_EditBox:getHeightFromText() end

---@param value boolean
function ReGui_EditBox:setHeightFromText(value) end

---@return integer
function ReGui_EditBox:getMaxTextLength() end

---@param value integer
function ReGui_EditBox:setMaxTextLength(value) end

---@return boolean
function ReGui_EditBox:getMultiLine() end

---@param value boolean
function ReGui_EditBox:setMultiLine(value) end

---@return string
function ReGui_EditBox:getOnTextEdit() end

---@param value string
function ReGui_EditBox:setOnTextEdit(value) end

---@return string
function ReGui_EditBox:getOnTextEnter() end

---@param value string
function ReGui_EditBox:setOnTextEnter(value) end

---@return boolean
function ReGui_EditBox:getPassword() end

---@param value boolean
function ReGui_EditBox:setPassword(value) end

---@return boolean
function ReGui_EditBox:getReadOnly() end

---@param value boolean
function ReGui_EditBox:setReadOnly(value) end

---@return boolean
function ReGui_EditBox:getStatic() end

---@param value boolean
function ReGui_EditBox:setStatic(value) end

---@return boolean
function ReGui_EditBox:getWordWrap() end

---@param value boolean
function ReGui_EditBox:setWordWrap(value) end

---Plays an effect of the game inside the widget.
---It has one effect, called `default`. Put a list of effects in the custom property `Effects` for more.
---@class ReGui.EffectBox : ReGui.GuiObject
---@field cropEffect boolean Whether the effect is cut off at the edge of the widget.
---@field effectName string The effect to play, like `Gui - UpgradeIcon`.
---@field effectOffset ReGui.Vector2 Where the effect is from the top left of the widget.
---@field inEffectLayer boolean Whether the effect is drawn in the layer of the effects.
---@field playState string What the effect does: Stopped, Auto playing, Auto play off or Auto play once.
---@field resetPlayOnce boolean Whether an effect that is `Auto play once` may play once more.
local ReGui_EffectBox = {}

---@return boolean
function ReGui_EffectBox:getCropEffect() end

---@param value boolean
function ReGui_EffectBox:setCropEffect(value) end

---@return string
function ReGui_EffectBox:getEffectName() end

---@param value string
function ReGui_EffectBox:setEffectName(value) end

---@return ReGui.Vector2
function ReGui_EffectBox:getEffectOffset() end

---@param value ReGui.Vector2
function ReGui_EffectBox:setEffectOffset(value) end

---@return boolean
function ReGui_EffectBox:getInEffectLayer() end

---@param value boolean
function ReGui_EffectBox:setInEffectLayer(value) end

---@return string
function ReGui_EffectBox:getPlayState() end

---@param value string
function ReGui_EffectBox:setPlayState(value) end

---@return boolean
function ReGui_EffectBox:getResetPlayOnce() end

---@param value boolean
function ReGui_EffectBox:setResetPlayOnce(value) end

---A skinned widget container.
---@class ReGui.Frame : ReGui.GuiObject
---@field skin string MyGUI skin used to draw the frame.
local ReGui_Frame = {}

---@return string
function ReGui_Frame:getSkin() end

---@param value string
function ReGui_Frame:setSkin(value) end

---A widget with a position and a size relative to its parent.
---Inherit from it to get them, and to render the children.
---Not creatable.
---@class ReGui.GuiObject : ReGui.Instance
---@field alpha number How opaque the widget is, from 0 (invisible) to 1.
---@field anchorPoint ReGui.Vector2 The point of the widget that position refers to, from (0, 0) (top left) to (1, 1) (bottom right).
---@field color Color The colour the widget is tinted with.
---@field enabled boolean Whether the widget reacts to the mouse and the keyboard.
---@field layoutOrder integer The place among its siblings when a layout component orders them: smaller comes first.
---@field layoutRule string How the children are placed: Absolute, Horizontal, Vertical, Grid, Center or HorizontalRight.
---@field position ReGui.UDim2 Position relative to the parent.
---@field size ReGui.UDim2 Size relative to the parent.
---@field visible boolean Whether the widget and its children are shown.
local ReGui_GuiObject = {}

---@return number
function ReGui_GuiObject:getAlpha() end

---@param value number
function ReGui_GuiObject:setAlpha(value) end

---@return ReGui.Vector2
function ReGui_GuiObject:getAnchorPoint() end

---@param value ReGui.Vector2
function ReGui_GuiObject:setAnchorPoint(value) end

---@return Color
function ReGui_GuiObject:getColor() end

---@param value Color
function ReGui_GuiObject:setColor(value) end

---@return boolean
function ReGui_GuiObject:getEnabled() end

---@param value boolean
function ReGui_GuiObject:setEnabled(value) end

---@return integer
function ReGui_GuiObject:getLayoutOrder() end

---@param value integer
function ReGui_GuiObject:setLayoutOrder(value) end

---@return string
function ReGui_GuiObject:getLayoutRule() end

---@param value string
function ReGui_GuiObject:setLayoutRule(value) end

---@return ReGui.UDim2
function ReGui_GuiObject:getPosition() end

---@param value ReGui.UDim2
function ReGui_GuiObject:setPosition(value) end

---@return ReGui.UDim2
function ReGui_GuiObject:getSize() end

---@param value ReGui.UDim2
function ReGui_GuiObject:setSize(value) end

---@return boolean
function ReGui_GuiObject:getVisible() end

---@param value boolean
function ReGui_GuiObject:setVisible(value) end

---A handle that is dragged along a track, like the slider of the game. It picks a whole number from 1 to `sliderRange`.
---@class ReGui.HorizontalSliderBox : ReGui.GuiObject
---@field onSliderChanged string Called with the name of the slider and its position while the handle moves.
---@field onSliderReleased string Called with the name of the slider and its position when the handle is let go.
---@field sliderPosition number The position of the handle, from 1 to `sliderRange`.
---@field sliderRange number How many positions the slider has.
---@field sliderRangeLimit number The handle cannot go past this position. 0 is no limit.
local ReGui_HorizontalSliderBox = {}

---@return string
function ReGui_HorizontalSliderBox:getOnSliderChanged() end

---@param value string
function ReGui_HorizontalSliderBox:setOnSliderChanged(value) end

---@return string
function ReGui_HorizontalSliderBox:getOnSliderReleased() end

---@param value string
function ReGui_HorizontalSliderBox:setOnSliderReleased(value) end

---@return number
function ReGui_HorizontalSliderBox:getSliderPosition() end

---@param value number
function ReGui_HorizontalSliderBox:setSliderPosition(value) end

---@return number
function ReGui_HorizontalSliderBox:getSliderRange() end

---@param value number
function ReGui_HorizontalSliderBox:setSliderRange(value) end

---@return number
function ReGui_HorizontalSliderBox:getSliderRangeLimit() end

---@param value number
function ReGui_HorizontalSliderBox:setSliderRangeLimit(value) end

---Text with markup that wraps over several lines.
---@class ReGui.HyperTextBox : ReGui.Label
local ReGui_HyperTextBox = {}

---A line of text with markup, like `<p color="#ff8800">orange</p>`. It is centered when `centerContent` is on.
---@class ReGui.HyperTextLine : ReGui.Label
---@field centerContent boolean Whether the line is centered in the widget.
local ReGui_HyperTextLine = {}

---@return boolean
function ReGui_HyperTextLine:getCenterContent() end

---@param value boolean
function ReGui_HyperTextLine:setCenterContent(value) end

---A widget that shows a picture.
---@class ReGui.Image : ReGui.ImageBox
---@field image string Path of the picture, relative to the GUI image folders, like `gui_icon_popup_alert.png`.
---@field imageGroup string Group in the resource set, like `ItemIcons`.
---@field imageName string Picture in the group, like the uuid of an item.
---@field imageResource string Name of an image resource set, like `ItemIconsSetSurvival0`. Used with `imageGroup` and `imageName`.
local ReGui_Image = {}

---@return string
function ReGui_Image:getImage() end

---@param value string
function ReGui_Image:setImage(value) end

---@return string
function ReGui_Image:getImageGroup() end

---@param value string
function ReGui_Image:setImageGroup(value) end

---@return string
function ReGui_Image:getImageName() end

---@param value string
function ReGui_Image:setImageName(value) end

---@return string
function ReGui_Image:getImageResource() end

---@param value string
function ReGui_Image:setImageResource(value) end

---The base of the widgets that show a picture: it has the skin and the click, and the subclass says which picture.
---Not creatable.
---@class ReGui.ImageBox : ReGui.GuiObject
---@field onClick string Called with the name of the widget when it is clicked. The widget then takes the mouse.
---@field skin string MyGUI skin the picture is drawn with.
local ReGui_ImageBox = {}

---@return string
function ReGui_ImageBox:getOnClick() end

---@param value string
function ReGui_ImageBox:setOnClick(value) end

---@return string
function ReGui_ImageBox:getSkin() end

---@param value string
function ReGui_ImageBox:setSkin(value) end

---A grid of the items of a container (`sm.container`). Items are dragged between boxes, and with shift they go to the drop container.
---@class ReGui.JsonContainerBox : ReGui.GuiObject
---@field addScrollSlider boolean Whether a slider scrolls the grid.
---@field automaticTransactions boolean Whether the box moves and swaps the items itself when they are dragged around.
---@field containerId number The id of the container to show. -1 shows none.
---@field containerOffset ReGui.Vector2 Where the grid is from the top left of the widget.
---@field containerSize ReGui.Vector2 How many slots wide and high the grid is. 0 fills the widget.
---@field dropContainerId number The id of the container that items go to when they are shift clicked. -1 is none.
---@field itemEndDragCallback string Called with the name of the box, the id of the container and the slot when an item is dragged out of the box.
---@field itemSize ReGui.Vector2 The size of a slot.
---@field sliderOffset ReGui.Vector2 Where the slider is from the top left of the widget.
---@field sliderSize ReGui.Vector2 The size of the slider.
local ReGui_JsonContainerBox = {}

---@return boolean
function ReGui_JsonContainerBox:getAddScrollSlider() end

---@param value boolean
function ReGui_JsonContainerBox:setAddScrollSlider(value) end

---@return boolean
function ReGui_JsonContainerBox:getAutomaticTransactions() end

---@param value boolean
function ReGui_JsonContainerBox:setAutomaticTransactions(value) end

---@return number
function ReGui_JsonContainerBox:getContainerId() end

---@param value number
function ReGui_JsonContainerBox:setContainerId(value) end

---@return ReGui.Vector2
function ReGui_JsonContainerBox:getContainerOffset() end

---@param value ReGui.Vector2
function ReGui_JsonContainerBox:setContainerOffset(value) end

---@return ReGui.Vector2
function ReGui_JsonContainerBox:getContainerSize() end

---@param value ReGui.Vector2
function ReGui_JsonContainerBox:setContainerSize(value) end

---@return number
function ReGui_JsonContainerBox:getDropContainerId() end

---@param value number
function ReGui_JsonContainerBox:setDropContainerId(value) end

---@return string
function ReGui_JsonContainerBox:getItemEndDragCallback() end

---@param value string
function ReGui_JsonContainerBox:setItemEndDragCallback(value) end

---@return ReGui.Vector2
function ReGui_JsonContainerBox:getItemSize() end

---@param value ReGui.Vector2
function ReGui_JsonContainerBox:setItemSize(value) end

---@return ReGui.Vector2
function ReGui_JsonContainerBox:getSliderOffset() end

---@param value ReGui.Vector2
function ReGui_JsonContainerBox:setSliderOffset(value) end

---@return ReGui.Vector2
function ReGui_JsonContainerBox:getSliderSize() end

---@param value ReGui.Vector2
function ReGui_JsonContainerBox:setSliderSize(value) end

---A widget that shows text.
---@class ReGui.Label : ReGui.GuiObject
---@field font string Name of the font, like `SM_Text` or `SM_HeaderTiny`.
---@field localize boolean Whether `#{KEY}` in the text is replaced by a translation.
---@field skin string MyGUI skin the text is drawn on.
---@field text string The text. A `#{KEY}` is replaced by the translation of that key unless `localize` is off.
---@field textAlign string Where the text sits: Left, Center, Right, Top, Bottom, Top Left, HStretch and the other MyGUI alignments.
---@field textColor Color Colour of the text.
---@field textShadow boolean Whether the text has a shadow.
---@field textShadowColor Color Colour of the shadow.
local ReGui_Label = {}

---@return string
function ReGui_Label:getFont() end

---@param value string
function ReGui_Label:setFont(value) end

---@return boolean
function ReGui_Label:getLocalize() end

---@param value boolean
function ReGui_Label:setLocalize(value) end

---@return string
function ReGui_Label:getSkin() end

---@param value string
function ReGui_Label:setSkin(value) end

---@return string
function ReGui_Label:getText() end

---@param value string
function ReGui_Label:setText(value) end

---@return string
function ReGui_Label:getTextAlign() end

---@param value string
function ReGui_Label:setTextAlign(value) end

---@return Color
function ReGui_Label:getTextColor() end

---@param value Color
function ReGui_Label:setTextColor(value) end

---@return boolean
function ReGui_Label:getTextShadow() end

---@param value boolean
function ReGui_Label:setTextShadow(value) end

---@return Color
function ReGui_Label:getTextShadowColor() end

---@param value Color
function ReGui_Label:setTextShadowColor(value) end

---Shows an item or a blueprint in 3D, like the game's own PreviewBox.
---The editor draws a blueprint as boxes; in the game it is the real model.
---@class ReGui.PreviewBox : ReGui.GuiObject
---@field blueprintPreviewPath string The path of a blueprint to show, like `$CONTENT_DATA/Blueprints/car/blueprint.json`.
---@field itemPreview string The uuid of an item to show. Do not use it together with a blueprint.
local ReGui_PreviewBox = {}

---@return string
function ReGui_PreviewBox:getBlueprintPreviewPath() end

---@param value string
function ReGui_PreviewBox:setBlueprintPreviewPath(value) end

---@return string
function ReGui_PreviewBox:getItemPreview() end

---@param value string
function ReGui_PreviewBox:setItemPreview(value) end

---A bar that fills from the left.
---@class ReGui.ProgressBar : ReGui.GuiObject
---@field backgroundSkin string MyGUI skin of the bar behind the fill.
---@field fillSkin string MyGUI skin of the fill.
---@field progress number How much of the bar is filled, from 0 to 1.
local ReGui_ProgressBar = {}

---@return string
function ReGui_ProgressBar:getBackgroundSkin() end

---@param value string
function ReGui_ProgressBar:setBackgroundSkin(value) end

---@return string
function ReGui_ProgressBar:getFillSkin() end

---@param value string
function ReGui_ProgressBar:setFillSkin(value) end

---@return number
function ReGui_ProgressBar:getProgress() end

---@param value number
function ReGui_ProgressBar:setProgress(value) end

---Root interface that owns a JsonGui.
---@class ReGui.ReGuiInterface : ReGui.Instance
---@field gui JsonGui The JsonGui the interface draws to.
local ReGui_ReGuiInterface = {}

---A panel that scrolls the widgets inside it.
---@class ReGui.ScrollView : ReGui.GuiObject
---@field bottomAnchored boolean Whether the view stays at the bottom as content is added, like a chat log.
---@field gridItemSize ReGui.Vector2 The size of the children when `layoutRule` is Grid.
---@field skin string MyGUI skin of the panel and its scroll bar.
local ReGui_ScrollView = {}

---@return boolean
function ReGui_ScrollView:getBottomAnchored() end

---@param value boolean
function ReGui_ScrollView:setBottomAnchored(value) end

---@return ReGui.Vector2
function ReGui_ScrollView:getGridItemSize() end

---@param value ReGui.Vector2
function ReGui_ScrollView:setGridItemSize(value) end

---@return string
function ReGui_ScrollView:getSkin() end

---@param value string
function ReGui_ScrollView:setSkin(value) end

---Keeps the width and the height of its parent in a fixed ratio.
---@class ReGui.UIAspectRatioConstraint : ReGui.UIComponent
---@field aspectRatio number The width divided by the height to keep.
---@field aspectType string FitWithinMaxSize shrinks the widget to the ratio inside its size; ScaleWithParentSize derives one axis from the other.
---@field dominantAxis string The axis that is kept when the aspect type is ScaleWithParentSize.
local ReGui_UIAspectRatioConstraint = {}

---@return number
function ReGui_UIAspectRatioConstraint:getAspectRatio() end

---@param value number
function ReGui_UIAspectRatioConstraint:setAspectRatio(value) end

---@return string
function ReGui_UIAspectRatioConstraint:getAspectType() end

---@param value string
function ReGui_UIAspectRatioConstraint:setAspectType(value) end

---@return string
function ReGui_UIAspectRatioConstraint:getDominantAxis() end

---@param value string
function ReGui_UIAspectRatioConstraint:setDominantAxis(value) end

---A widget modifier without a picture of its own: it changes how its parent lays out or sizes widgets.
---Not creatable.
---@class ReGui.UIComponent : ReGui.Instance
local ReGui_UIComponent = {}

---Tells a list layout how its parent grows, shrinks and aligns.
---@class ReGui.UIFlexItem : ReGui.UIComponent
---@field flexMode string None keeps the size, Grow and Shrink use free or missing space, Fill does both from a size of zero, Custom uses the ratios.
---@field growRatio number How much of the free space the widget takes, compared to the other growing widgets, when the flex mode is Custom.
---@field itemLineAlignment string How the widget is aligned across the list, overriding the list. Automatic uses the list's setting.
---@field shrinkRatio number How much of the missing space the widget gives up, compared to the other shrinking widgets, when the flex mode is Custom.
local ReGui_UIFlexItem = {}

---@return string
function ReGui_UIFlexItem:getFlexMode() end

---@param value string
function ReGui_UIFlexItem:setFlexMode(value) end

---@return number
function ReGui_UIFlexItem:getGrowRatio() end

---@param value number
function ReGui_UIFlexItem:setGrowRatio(value) end

---@return string
function ReGui_UIFlexItem:getItemLineAlignment() end

---@param value string
function ReGui_UIFlexItem:setItemLineAlignment(value) end

---@return number
function ReGui_UIFlexItem:getShrinkRatio() end

---@param value number
function ReGui_UIFlexItem:setShrinkRatio(value) end

---Places the children of its parent in a grid of equally sized cells.
---@class ReGui.UIGridLayout : ReGui.UIComponent
---@field cellPadding ReGui.UDim2 The space between two cells.
---@field cellSize ReGui.UDim2 The size of a cell, relative to the size of the parent.
---@field fillDirection string Whether the grid fills rows (Horizontal) or columns (Vertical) first.
---@field fillDirectionMaxCells integer The most cells in a row or a column, or 0 for as many as fit.
---@field horizontalAlignment string Where the grid sits horizontally in the parent.
---@field sortOrder string Whether the children are ordered by their layout order or by their name.
---@field startCorner string The corner of the grid where the first child goes.
---@field verticalAlignment string Where the grid sits vertically in the parent.
local ReGui_UIGridLayout = {}

---@return ReGui.UDim2
function ReGui_UIGridLayout:getCellPadding() end

---@param value ReGui.UDim2
function ReGui_UIGridLayout:setCellPadding(value) end

---@return ReGui.UDim2
function ReGui_UIGridLayout:getCellSize() end

---@param value ReGui.UDim2
function ReGui_UIGridLayout:setCellSize(value) end

---@return string
function ReGui_UIGridLayout:getFillDirection() end

---@param value string
function ReGui_UIGridLayout:setFillDirection(value) end

---@return integer
function ReGui_UIGridLayout:getFillDirectionMaxCells() end

---@param value integer
function ReGui_UIGridLayout:setFillDirectionMaxCells(value) end

---@return string
function ReGui_UIGridLayout:getHorizontalAlignment() end

---@param value string
function ReGui_UIGridLayout:setHorizontalAlignment(value) end

---@return string
function ReGui_UIGridLayout:getSortOrder() end

---@param value string
function ReGui_UIGridLayout:setSortOrder(value) end

---@return string
function ReGui_UIGridLayout:getStartCorner() end

---@param value string
function ReGui_UIGridLayout:setStartCorner(value) end

---@return string
function ReGui_UIGridLayout:getVerticalAlignment() end

---@param value string
function ReGui_UIGridLayout:setVerticalAlignment(value) end

---Places the children of its parent in a row or a column.
---@class ReGui.UIListLayout : ReGui.UIComponent
---@field fillDirection string Whether the children are placed in a row (Horizontal) or a column (Vertical).
---@field horizontalAlignment string Where the children sit horizontally when there is free space.
---@field horizontalFlex string How free horizontal space is shared in a row: Fill grows the children, the Space modes spread them.
---@field itemLineAlignment string How the children are aligned across the list. Automatic follows the alignment of the cross axis.
---@field padding ReGui.UDim The space between two children.
---@field sortOrder string Whether the children are ordered by their layout order or by their name.
---@field verticalAlignment string Where the children sit vertically when there is free space.
---@field verticalFlex string How free vertical space is shared in a column: Fill grows the children, the Space modes spread them.
---@field wraps boolean Whether children that do not fit continue on a new line.
local ReGui_UIListLayout = {}

---@return string
function ReGui_UIListLayout:getFillDirection() end

---@param value string
function ReGui_UIListLayout:setFillDirection(value) end

---@return string
function ReGui_UIListLayout:getHorizontalAlignment() end

---@param value string
function ReGui_UIListLayout:setHorizontalAlignment(value) end

---@return string
function ReGui_UIListLayout:getHorizontalFlex() end

---@param value string
function ReGui_UIListLayout:setHorizontalFlex(value) end

---@return string
function ReGui_UIListLayout:getItemLineAlignment() end

---@param value string
function ReGui_UIListLayout:setItemLineAlignment(value) end

---@return ReGui.UDim
function ReGui_UIListLayout:getPadding() end

---@param value ReGui.UDim
function ReGui_UIListLayout:setPadding(value) end

---@return string
function ReGui_UIListLayout:getSortOrder() end

---@param value string
function ReGui_UIListLayout:setSortOrder(value) end

---@return string
function ReGui_UIListLayout:getVerticalAlignment() end

---@param value string
function ReGui_UIListLayout:setVerticalAlignment(value) end

---@return string
function ReGui_UIListLayout:getVerticalFlex() end

---@param value string
function ReGui_UIListLayout:setVerticalFlex(value) end

---@return boolean
function ReGui_UIListLayout:getWraps() end

---@param value boolean
function ReGui_UIListLayout:setWraps(value) end

---Adds empty space around its parent, which a layout of the grandparent keeps clear.
---@class ReGui.UIMargin : ReGui.UIComponent
---@field marginBottom ReGui.UDim The space below the widget, relative to the height of its container.
---@field marginLeft ReGui.UDim The space left of the widget, relative to the width of its container.
---@field marginRight ReGui.UDim The space right of the widget, relative to the width of its container.
---@field marginTop ReGui.UDim The space above the widget, relative to the height of its container.
local ReGui_UIMargin = {}

---@return ReGui.UDim
function ReGui_UIMargin:getMarginBottom() end

---@param value ReGui.UDim
function ReGui_UIMargin:setMarginBottom(value) end

---@return ReGui.UDim
function ReGui_UIMargin:getMarginLeft() end

---@param value ReGui.UDim
function ReGui_UIMargin:setMarginLeft(value) end

---@return ReGui.UDim
function ReGui_UIMargin:getMarginRight() end

---@param value ReGui.UDim
function ReGui_UIMargin:setMarginRight(value) end

---@return ReGui.UDim
function ReGui_UIMargin:getMarginTop() end

---@param value ReGui.UDim
function ReGui_UIMargin:setMarginTop(value) end

---Insets the area in which the children of its parent are placed.
---@class ReGui.UIPadding : ReGui.UIComponent
---@field paddingBottom ReGui.UDim The inset from the bottom edge, relative to the height of the parent.
---@field paddingLeft ReGui.UDim The inset from the left edge, relative to the width of the parent.
---@field paddingRight ReGui.UDim The inset from the right edge, relative to the width of the parent.
---@field paddingTop ReGui.UDim The inset from the top edge, relative to the height of the parent.
local ReGui_UIPadding = {}

---@return ReGui.UDim
function ReGui_UIPadding:getPaddingBottom() end

---@param value ReGui.UDim
function ReGui_UIPadding:setPaddingBottom(value) end

---@return ReGui.UDim
function ReGui_UIPadding:getPaddingLeft() end

---@param value ReGui.UDim
function ReGui_UIPadding:setPaddingLeft(value) end

---@return ReGui.UDim
function ReGui_UIPadding:getPaddingRight() end

---@param value ReGui.UDim
function ReGui_UIPadding:setPaddingRight(value) end

---@return ReGui.UDim
function ReGui_UIPadding:getPaddingTop() end

---@param value ReGui.UDim
function ReGui_UIPadding:setPaddingTop(value) end

---Shows one child of its parent at a time, with the others waiting next to it.
---@class ReGui.UIPageLayout : ReGui.UIComponent
---@field circular boolean Whether the last page leads back to the first. Stored only; the editor does not use it.
---@field currentPage string The name of the page that is shown. The first page is shown when no page has this name.
---@field fillDirection string Whether the pages wait next to each other (Horizontal) or above each other (Vertical).
---@field padding ReGui.UDim The space between two pages.
---@field sortOrder string Whether the pages are ordered by their layout order or by their name.
local ReGui_UIPageLayout = {}

---@return boolean
function ReGui_UIPageLayout:getCircular() end

---@param value boolean
function ReGui_UIPageLayout:setCircular(value) end

---@return string
function ReGui_UIPageLayout:getCurrentPage() end

---@param value string
function ReGui_UIPageLayout:setCurrentPage(value) end

---@return string
function ReGui_UIPageLayout:getFillDirection() end

---@param value string
function ReGui_UIPageLayout:setFillDirection(value) end

---@return ReGui.UDim
function ReGui_UIPageLayout:getPadding() end

---@param value ReGui.UDim
function ReGui_UIPageLayout:setPadding(value) end

---@return string
function ReGui_UIPageLayout:getSortOrder() end

---@param value string
function ReGui_UIPageLayout:setSortOrder(value) end

---Limits the size of its parent.
---@class ReGui.UISizeConstraint : ReGui.UIComponent
---@field maxSize ReGui.Vector2 The largest width and height of the widget, in 720 units.
---@field minSize ReGui.Vector2 The smallest width and height of the widget, in 720 units.
local ReGui_UISizeConstraint = {}

---@return ReGui.Vector2
function ReGui_UISizeConstraint:getMaxSize() end

---@param value ReGui.Vector2
function ReGui_UISizeConstraint:setMaxSize(value) end

---@return ReGui.Vector2
function ReGui_UISizeConstraint:getMinSize() end

---@param value ReGui.Vector2
function ReGui_UISizeConstraint:setMinSize(value) end

---Places the children of its parent as rows (or columns) whose own children are the cells of a table.
---@class ReGui.UITableLayout : ReGui.UIComponent
---@field fillEmptySpaceColumns boolean Whether the columns share the width the table does not need.
---@field fillEmptySpaceRows boolean Whether the rows share the height the table does not need.
---@field majorAxis string Whether the children of the parent are the rows (RowMajor) or the columns (ColumnMajor).
---@field padding ReGui.UDim2 The space between two columns (x) and between two rows (y).
local ReGui_UITableLayout = {}

---@return boolean
function ReGui_UITableLayout:getFillEmptySpaceColumns() end

---@param value boolean
function ReGui_UITableLayout:setFillEmptySpaceColumns(value) end

---@return boolean
function ReGui_UITableLayout:getFillEmptySpaceRows() end

---@param value boolean
function ReGui_UITableLayout:setFillEmptySpaceRows(value) end

---@return string
function ReGui_UITableLayout:getMajorAxis() end

---@param value string
function ReGui_UITableLayout:setMajorAxis(value) end

---@return ReGui.UDim2
function ReGui_UITableLayout:getPadding() end

---@param value ReGui.UDim2
function ReGui_UITableLayout:setPadding(value) end

---A widget that plays a video made by the video converter of the ReGui editor (File > Convert Video).
---@class ReGui.VideoWidget : ReGui.ImageBox
---@field cutOff string How the soundtrack stops when the video pauses, ends or loops: `fade` lowers the volume, `immediate` stops it at once, `pitch` lowers the pitch (and the volume) like a record that slows down, `finish` lets the sound play to its end. `fade` and `pitch` last `fadeTime` seconds.
---@field fadeTime number How long a `fade` or `pitch` cut-off takes, in seconds.
---@field frame integer The playhead as a frame number, from 0: the slider. It moves with `time`, and setting it jumps to that frame.
---@field lastFrame integer The number of the last frame of the video. It is the end of the `frame` slider; changing it does nothing.
---@field loop boolean Whether the video starts again when it ends.
---@field memoryMode string `window` loads only the sheets around the playhead early; `resident` loads each sheet when it is first shown and keeps it.
---@field pitch number The pitch of the soundtrack as a factor on top of `speed`: 2 is an octave higher. The sound plays faster as it goes higher, so anything but 1 drifts away from the picture.
---@field playing boolean Whether the video is playing. A video that is set to play starts at the first draw.
---@field preloadTime number How many seconds of video ahead of the playhead are loaded early, so showing a sheet does not stall. A busy video needs about two; more costs memory (a sheet is about 15 MB of texture at 720p).
---@field sound boolean Whether the soundtrack plays with the picture (when the video has one and the game can play it).
---@field source string The video folder, like `$CONTENT_DATA/Videos/intro.revideo`. `$CONTENT_DATA` is the mod that builds the interface.
---@field speed number How fast it plays; 1 is normal speed.
---@field time number The playhead: seconds into the video. It follows the video while it plays; set it to jump to a time (limited to the length of the video).
---@field volume number How loud the soundtrack is: 1 is as converted, 0 is silent, up to 2 is twice as loud. Needs a video converted with the editor of this version.
---@field videoTime number The seconds into the video.
local ReGui_VideoWidget = {}

---@return string
function ReGui_VideoWidget:getCutOff() end

---@param value string
function ReGui_VideoWidget:setCutOff(value) end

---@return number
function ReGui_VideoWidget:getFadeTime() end

---@param value number
function ReGui_VideoWidget:setFadeTime(value) end

---@return integer
function ReGui_VideoWidget:getFrame() end

---@param value integer
function ReGui_VideoWidget:setFrame(value) end

---@return integer
function ReGui_VideoWidget:getLastFrame() end

---@param value integer
function ReGui_VideoWidget:setLastFrame(value) end

---@return boolean
function ReGui_VideoWidget:getLoop() end

---@param value boolean
function ReGui_VideoWidget:setLoop(value) end

---@return string
function ReGui_VideoWidget:getMemoryMode() end

---@param value string
function ReGui_VideoWidget:setMemoryMode(value) end

---@return number
function ReGui_VideoWidget:getPitch() end

---@param value number
function ReGui_VideoWidget:setPitch(value) end

---@return boolean
function ReGui_VideoWidget:getPlaying() end

---@param value boolean
function ReGui_VideoWidget:setPlaying(value) end

---@return number
function ReGui_VideoWidget:getPreloadTime() end

---@param value number
function ReGui_VideoWidget:setPreloadTime(value) end

---@return boolean
function ReGui_VideoWidget:getSound() end

---@param value boolean
function ReGui_VideoWidget:setSound(value) end

---@return string
function ReGui_VideoWidget:getSource() end

---@param value string
function ReGui_VideoWidget:setSource(value) end

---@return number
function ReGui_VideoWidget:getSpeed() end

---@param value number
function ReGui_VideoWidget:setSpeed(value) end

---@return number
function ReGui_VideoWidget:getTime() end

---@param value number
function ReGui_VideoWidget:setTime(value) end

---@return number
function ReGui_VideoWidget:getVolume() end

---@param value number
function ReGui_VideoWidget:setVolume(value) end

---The length of the video in seconds; 0 when it could not be read.
---@return number
function ReGui_VideoWidget:getDuration() end

---Whether the video played to its end (a video that loops never does).
---@return boolean
function ReGui_VideoWidget:isFinished() end

---Whether the video is playing.
---@return boolean
function ReGui_VideoWidget:isPlaying() end

---Pauses the video where it is.
function ReGui_VideoWidget:pause() end

---Starts the video, or continues it. A video that ended starts again from the beginning.
function ReGui_VideoWidget:play() end

---Jumps to a time in the video, in seconds from the start (limited to the length of the video). The sound restarts there when the video is playing.
---@param seconds number The time to jump to, in seconds from the start.
function ReGui_VideoWidget:seek(seconds) end

---Sets the function that is called with the widget when the video ends. Nil removes it.
---@param callback fun(video: ReGui.VideoWidget)|nil Called with the widget, or nil to remove it.
function ReGui_VideoWidget:setOnEnded(callback) end

---Stops the video and goes back to the first picture.
function ReGui_VideoWidget:stop() end

---A window with a caption bar that can be dragged and resized. Its children go inside the window.
---@class ReGui.Window : ReGui.Label
---@field maxSize ReGui.Vector2 The largest size the window can be resized to.
---@field minSize ReGui.Vector2 The smallest size the window can be resized to.
---@field movable boolean Whether the window can be dragged by its caption bar.
---@field snap boolean Whether the window snaps to the edges of its parent and of other windows while it is dragged.
local ReGui_Window = {}

---@return ReGui.Vector2
function ReGui_Window:getMaxSize() end

---@param value ReGui.Vector2
function ReGui_Window:setMaxSize(value) end

---@return ReGui.Vector2
function ReGui_Window:getMinSize() end

---@param value ReGui.Vector2
function ReGui_Window:setMinSize(value) end

---@return boolean
function ReGui_Window:getMovable() end

---@param value boolean
function ReGui_Window:setMovable(value) end

---@return boolean
function ReGui_Window:getSnap() end

---@param value boolean
function ReGui_Window:setSnap(value) end