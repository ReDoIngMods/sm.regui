---@meta
-- The tables of the library that the code uses but the API does not describe, so the language server knows the fields of `sm.regui` that the files add to it.
-- Written by hand: the generated `ReGui.d.lua` only holds the API.

---@class ReGui
---@field arithmetic table Arithmetic for the types the library defines.
---@field editorMeta table Makes the meta text of the editor.
---@field errorHandler table Checks the arguments of the functions of the library.
---@field instanceManager table Keeps the instance classes and defines their members.
---@field metaGenerator table Describes the types of the library and makes the meta text. Addons use `sm.regui.meta`.
---@field propertyValues table Resolves the values of properties.
---@field tableToMetatable table<table, table> The metatable of every table that is a type of the library, by table, with weak keys.
---@field uiLayout table Lays out the children of a widget.
---@field widgetLoader table Loads the types and widgets that a widget database lists.

-- Added to the JsonGui of Scrap Mechanic by the editor.

---@class JsonGui
---@field getWidgetBounds fun(self: JsonGui, path: string[]): integer?, integer?, integer?, integer? The position and size of the widget at a path of names, in pixels. Nil if there is none.
---@field getWidgetPathAt fun(self: JsonGui, x: number, y: number): string[]? The path of names of the widget under a point, in pixels. Nil if there is none.
