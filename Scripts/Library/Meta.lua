sm.regui.meta = {}

function sm.regui.meta.defineType(tbl, definition)
    sm.regui.metaGenerator.defineType(tbl, definition)
end

function sm.regui.meta.defineFunction(tbl, definition)
    sm.regui.metaGenerator.defineFunction(tbl, definition)
end

function sm.regui.meta.generateMeta()
    return sm.regui.metaGenerator.generateMeta()
end

--- Describes the types and functions of an addon, and makes the meta file for the language server.
---@owner ReGui
---@member meta

--- What an addon needs to describe its own types and functions. The functions of `sm.regui.metaGenerator` that do the work are not part of the API.
sm.regui.metaGenerator.defineType(sm.regui.meta, {
    name = "ReGui.Meta",
    variable = "meta",
    namespace = true,
    functions = {
        --- Describes a table of the addon, and checks the table against the description. A table in `sm.regui` is taken out again when the addon is turned off.
        ---@arg tbl The table that is described.
        ---@arg definition The description: `name`, and optionally `fields`, `functions`, `namespace`, `variable` and `assignTo`.
        {
            name = "defineType",
            parameters = { { "tbl", "table" }, { "definition", "table" } }
        },
        --- Adds a function to a table that was described with `defineType`, and checks calls against it.
        ---@arg tbl The table that was described.
        ---@arg definition The function: `name`, and optionally `parameters`, `returnType`, `static` and `overloads`.
        {
            name = "defineFunction",
            parameters = { { "tbl", "table" }, { "definition", "table" } }
        },
        --- Makes the text of the meta file for the language server: ReGui and every addon that is loaded.
        {
            name = "generateMeta",
            returnType = "string"
        }
    }
})
