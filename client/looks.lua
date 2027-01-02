-- The player's theme for the ez windows (ui/looks.js, ui/looks.css).
-- Whoever lets players pick one calls exports.ez_bridge:SetLook("saloon", "purple", "214, 150, 58")
--   look: a name from ui/looks.css, nil or "" for the normal look. bg: one of its background colours, or nil.
--   colour: an own highlight colour "r, g, b", or nil for the theme's.
-- Only for show, and only on this player's screen: who may use a theme is for the caller to check.

local current = {}

local function text(value)
    return type(value) == "string" and value ~= "" and #value <= 20 and value or nil
end

exports("SetLook", function(look, bg, colour)
    look = text(look)
    current = look and { look = look, bg = text(bg), colour = text(colour) } or {}
end)

exports("GetLook", function()
    return current.look, current.bg, current.colour
end)

-- asked by the pages of other scripts
RegisterNUICallback("look", function(_, cb)
    cb({ look = current.look or "", bg = current.bg or "", colour = current.colour or "" })
end)
