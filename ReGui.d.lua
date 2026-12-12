---@diagnostic disable

-- NAMESPACE --
-- Everything reachable from `sm.regui`.

---ReGui is a GUI library built on top of JsonGui. Everything it offers lives in `sm.regui`.
---@class ReGui
---@field UDim ReGui.UDim Creates `ReGui.UDim` values, with `sm.regui.UDim.new`.
---@field UDim2 ReGui.UDim2 Creates `ReGui.UDim2` values, with `sm.regui.UDim2.new`, `fromScale` and `fromOffset`.
---@field Vector2 ReGui.Vector2 Creates `ReGui.Vector2` values, with `sm.regui.Vector2.new`.
---@field instances ReGui.Instances Defines, creates and renders instance classes.
local ReGui = {}

---Like the global `type`, but returns the class name of an instance or an instance class instead of `"table"`.
---@param v any
---@return type
function ReGui.type(v) end

---Like the global `enumType`, but understands the tables ReGui creates.
---@param object any
---@return integer
function ReGui.enumType(object) end

---Creates a root interface that owns a JsonGui. Shorthand for `sm.regui.instances.create("ReGui.ReGuiInterface")`.
---@return ReGui.ReGuiInterface
function ReGui.createGui() end

---Reads a `.relayout` file into a root interface that holds its widgets. Call `render` on it to draw it.
---Throws if the file cannot be read, is not a version 3 layout, or has a widget with an unknown type or property.
---@param path string The path of the file, like `$CONTENT_DATA/Gui/test.relayout`.
---@return ReGui.ReGuiInterface
function ReGui.createGuiFromLayout(path) end

---Returns the size of the window in 720 coords, like `sm.jsonGui.getViewSize`, but without rounding.
---@return number, number
function ReGui.getViewSize() end

sm.regui = ReGui

---Defines instance classes and creates instances of them.
---@class ReGui.Instances
local instances = {}

---Defines a new instance class.
---Once ReGui is loaded, the namespace `ReGui` is reserved, unless `REGUI_CONFIGURATION_DEBUG` is set.
---Throws if `name` is not in the format `Namespace.ClassName` or if `baseTypeName` names an unknown class.
---@param name string The type name, in the format `Namespace.ClassName`.
---@param description? string
---@param baseTypeName? string The type name of the class to inherit from.
---@return InstanceClass
function instances.defineClass(name, description, baseTypeName) end

---Creates an instance, without a parent. Throws if the class is unknown or cannot be created.
---@param typeName? string Defaults to `ReGui.Frame`.
---@return ReGui.Instance
function instances.create(typeName) end

---Returns an instance class. Throws if the class is unknown.
---@param typeName string
---@return InstanceClass
function instances.getClass(typeName) end

---Returns a copy of the table of all instance classes, by type name.
---@return table<string, InstanceClass>
function instances.getClasses() end

---Returns the text of the EmmyLua meta file of the whole library, which is `ReGui.d.lua`.
---@return string
function instances.generateMeta() end

---@deprecated Use defineClass instead.
---@param name string The type name, in the format `Namespace.ClassName`.
---@param description? string
---@param baseTypeName? string The type name of the class to inherit from.
---@return InstanceClass
function instances.defineInstanceClass(name, description, baseTypeName) end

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

---The description of the class.
---@return string
function InstanceClass:getDescription() end

---Sets the description of the class.
---@param description string
function InstanceClass:setDescription(description) end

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
---@param description string
function InstanceClass:defineProperty(name, types, description) end

---Documents a raw field that the class stores on its instances, in the meta file.
---@param name string
---@param typeName string
---@param description string
function InstanceClass:defineField(name, typeName, description) end

---Adds a function that every instance of the class has. Its first argument is the instance.
---@param name string
---@param func function
---@param description? string
---@param returnType? string The EmmyLua type the function returns.
function InstanceClass:defineMethod(name, func, description, returnType) end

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
---@field isDestroyed boolean Whether the instance is destroyed.
local ReGui_Instance = {}

---@return string
function ReGui_Instance:getName() end

---@param value string
function ReGui_Instance:setName(value) end

---@return ReGui.Instance|nil
function ReGui_Instance:getParent() end

---Throws if the instance or the new parent is destroyed, if the class is not parentable,
---or if the parent is the instance itself or one of its descendants.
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
---@return table
function ReGui_Instance:render() end

---Sets a property that is written into the layout as it is, for what the instance has no property of its own for.
---A property that the layout already has is not replaced. A nil value removes the custom property.
---Throws if the class does not allow custom properties.
---@param name string
---@param value any
function ReGui_Instance:setCustomProperty(name, value) end

---@class ReGui.Instance
local InstanceShorthands = {}

---@return ReGui.Frame
function InstanceShorthands:createFrame() end

---@class InstanceClass
local InstanceClassShorthands = {}

---@return ReGui.Frame
function InstanceClassShorthands:createFrame() end

---@return ReGui.ReGuiInterface
function InstanceClassShorthands:createReGuiInterface() end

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
---@field anchorPoint ReGui.Vector2 The point of the widget that position refers to, from (0, 0) (top left) to (1, 1) (bottom right).
---@field position ReGui.UDim2 Position relative to the parent.
---@field size ReGui.UDim2 Size relative to the parent.
local ReGui_GuiObject = {}

---@return ReGui.Vector2
function ReGui_GuiObject:getAnchorPoint() end

---@param value ReGui.Vector2
function ReGui_GuiObject:setAnchorPoint(value) end

---@return ReGui.UDim2
function ReGui_GuiObject:getPosition() end

---@param value ReGui.UDim2
function ReGui_GuiObject:setPosition(value) end

---@return ReGui.UDim2
function ReGui_GuiObject:getSize() end

---@param value ReGui.UDim2
function ReGui_GuiObject:setSize(value) end

---Root interface that owns a JsonGui.
---@class ReGui.ReGuiInterface : ReGui.Instance
---@field gui JsonGui The JsonGui the interface draws to.
local ReGui_ReGuiInterface = {}

---Returns the JsonGui layout generated from the interface and its descendants, without drawing it.
---@return table
function ReGui_ReGuiInterface:getGeneratedDOM() end