--- Writes a colour the way a JsonGui layout wants it: four numbers from 0 to 1, like `"1 0.5 0 1"`.
---@param color Color
---@return string
function sm.regui.getGuiColor(color)
    return string.format("%.6g %.6g %.6g %.6g", color.r, color.g, color.b, color.a)
end

--- Writes a colour the way a JsonGui layout wants it: four numbers from 0 to 1, like `"1 0.5 0 1"`.
---@arg color The colour.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "getGuiColor",
    parameters = {
        { "color", "Color" }
    },
    returnType = "string"
})

function sm.regui.getViewSize()
    local screenWidth, screenHeight = sm.gui.getScreenSize()
    local scale = 720.0 / screenHeight

    return screenWidth * scale, screenHeight * scale
end

--- Returns the size of the window in 720 coords, like `sm.jsonGui.getViewSize`, but without rounding.
sm.regui.metaGenerator.defineFunction(sm.regui, {
    name = "getViewSize",
    returnType = "number, number"
})
