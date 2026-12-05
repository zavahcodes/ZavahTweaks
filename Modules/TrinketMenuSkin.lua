-------------------------------------------------------------------------------
--  EllesmereUI Trinket Menu: gives Forever Trinket Menu's windows the
--  EllesmereUI look: the trinket and gear bars, the item list, the pinned
--  bars, the options window and its side windows.
--  It paints them all as BackdropTemplate frames (ApplyTooltipBackdrop, its
--  Classic/Flat/Dark skins, the bar and list border options, "none" clearing
--  the backdrop). BackdropSkin.lua takes over those backdrop calls (flat
--  art, EllesmereUI panel color and border grey, the addon's own alphas
--  kept; a cleared backdrop stays cleared) and skins the Blizzard widgets
--  inside (buttons, close buttons, checkboxes, input boxes).
--
--  The item icons get the EllesmereUI look (cropped, 1px black border)
--  whatever Forever Trinket Menu's own skin is: see SquareItemButton. The
--  secure combat lists keep its backdrop.
--
--  Nothing in Forever Trinket Menu is modified. Turning the option off needs
--  a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "trinketMenuSkin",
    name = "EllesmereUI Theme",
    defaults = {
        trinketMenuSkin = true,
    },
    options = {
        { type = "checkbox", key = "trinketMenuSkin", label = "Forever Trinket Menu",
          tooltip = "Gives Forever Trinket Menu's bars, item list and options the EllesmereUI style: flat panel "
              .. "color with a thin border, and EllesmereUI buttons, close buttons, checkboxes and input boxes. "
              .. "Item icons get a 1px black border. Its border options keep "
              .. "working. Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

-- Item buttons (bar, gear bar, pinned bars, item list, combat lists): the
-- EllesmereUI icon look, a cropped icon in a 1px black border. Forever
-- Trinket Menu builds every one of them with that border already
-- (button.flatBorder) and uses it for its own Flat skin; this turns it on
-- whatever its skin is, and keeps it on when it re-applies Classic or Dark.
-- Only textures are touched, so the secure buttons are safe, in combat too.
local ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }
local squared = setmetatable({}, { __mode = "k" })

local function SquareItemButton(button)
    local icon, border = button.icon, button.flatBorder
    if squared[button] or type(icon) ~= "table" or type(border) ~= "table"
        or not icon.SetTexCoord or not border.Show then
        return
    end
    squared[button] = true
    local normal = button.GetNormalTexture and button:GetNormalTexture()
    local busy = false
    local function Apply()
        busy = true
        icon:SetTexCoord(unpack(ICON_CROP))
        if normal then normal:SetAlpha(0) end
        border:Show()
        busy = false
    end
    hooksecurefunc(icon, "SetTexCoord", function() if not busy then Apply() end end)
    hooksecurefunc(border, "Hide", function() if not busy then Apply() end end)
    if normal then
        hooksecurefunc(normal, "SetAlpha", function(_, alpha)
            if not busy and alpha ~= 0 then Apply() end
        end)
    end
    Apply()
end

ns.BackdropSkin({
    addon = "ForeverTrinketMenu", prefix = "ForeverTrinketMenu", dbKey = "trinketMenuSkin",
    Visit = function(frame)
        if frame:IsObjectType("Button") then SquareItemButton(frame) end
    end,
})
