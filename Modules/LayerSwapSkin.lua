-------------------------------------------------------------------------------
--  EllesmereUI LayerSwap: gives LayerSwap's panel, mini bar, menus and options
--  page the EllesmereUI look.
--  LayerSwap paints its windows with plain color textures, not backdrops, so
--  this recolors those: EllesmereUI's panel color at the opacity LayerSwap
--  asks for (its two background sliders keep working) and a thin grey border.
--  BackdropSkin.lua skins the Blizzard widgets inside (buttons, close button,
--  checkboxes, sliders).
--
--  Nothing in LayerSwap is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "layerSwapSkin",
    name = "EllesmereUI Theme",
    defaults = {
        layerSwapSkin = true,
    },
    options = {
        { type = "checkbox", key = "layerSwapSkin", label = "LayerSwap",
          tooltip = "Gives LayerSwap's panel, mini bar, menus and options page the EllesmereUI style: flat panel "
              .. "color with a thin border, and EllesmereUI buttons, close button, checkboxes and sliders. "
              .. "LayerSwap's background sliders and Panel edges option keep working. "
              .. "Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

local BORDER = 0.2 -- EllesmereUI's window border grey, as in BackdropSkin.lua

local backgrounds = {} -- background texture -> { alpha, edges }
local done = {}        -- frames already skinned

-------------------------------------------------------------------------------
--  Backgrounds and borders
-------------------------------------------------------------------------------
local busy = false
local function PaintBackground(bg, S)
    local state = backgrounds[bg]
    local r, g, b = S.GetPanelColor()
    busy = true
    bg:SetColorTexture(r, g, b, state.alpha)
    busy = false
    -- A see-through mini bar has no border either.
    for _, edge in ipairs(state.edges) do edge:SetAlpha(state.alpha > 0 and 1 or 0) end
end

local function AddEdges(f)
    local edges = {}
    for _, side in ipairs({
        { "TOPLEFT", "TOPRIGHT", "SetHeight" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight" },
        { "TOPLEFT", "BOTTOMLEFT", "SetWidth" }, { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" },
    }) do
        local edge = f:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(BORDER, BORDER, BORDER, 1)
        edge:SetPoint(side[1])
        edge:SetPoint(side[2])
        edge[side[3]](edge, 1)
        edges[#edges + 1] = edge
    end
    return edges
end

local function SkinBackground(f, bg, alpha, edges, S)
    backgrounds[bg] = { alpha = alpha, edges = edges or AddEdges(f) }
    -- LayerSwap repaints it when its opacity slider moves: keep that opacity.
    hooksecurefunc(bg, "SetColorTexture", function(_, _, _, _, a)
        if busy then return end
        backgrounds[bg].alpha = a or 1
        PaintBackground(bg, S)
    end)
    PaintBackground(bg, S)
end

-- The opacity saved by one of LayerSwap's sliders (0-100), or its default.
local function SavedAlpha(key, default)
    local v = type(LayerSwapDB) == "table" and LayerSwapDB[key]
    if type(v) ~= "number" then v = default end
    return math.max(0, math.min(100, v)) / 100
end

-------------------------------------------------------------------------------
--  Button labels: white instead of gold. LayerSwap sets the Swap button's font
--  objects again every second, so they are swapped as they are set.
-------------------------------------------------------------------------------
local WHITE_FONT = {
    GameFontNormal = "GameFontHighlight",
    GameFontNormalSmall = "GameFontHighlightSmall",
}

local function WhitenLabel(button, font)
    if type(font) == "table" then font = font:GetName() end
    local white = font and WHITE_FONT[font]
    if white then button:SetNormalFontObject(white) end
end

local function SkinLabel(button)
    if not button then return end
    hooksecurefunc(button, "SetNormalFontObject", WhitenLabel)
    WhitenLabel(button, button:GetNormalFontObject())
end

-------------------------------------------------------------------------------
--  LayerSwap's windows, by name
-------------------------------------------------------------------------------
local function SkinMenu(f, S)
    -- The menus keep no reference to their background: it is their only texture.
    local bg = f:GetRegions()
    if bg then SkinBackground(f, bg, 0.92, nil, S) end
end

local windows = {
    LayerSwapPanel = function(p, S)
        -- Its own edges, so its Panel edges option keeps showing and hiding them.
        for _, edge in ipairs(p.edges) do edge:SetColorTexture(BORDER, BORDER, BORDER, 1) end
        SkinBackground(p, p.bg, SavedAlpha("panelBackground", 92), {}, S)
        S.White(p.title)
        SkinLabel(p.lineButton)
        SkinLabel(p.swapButton)
        SkinLabel(p.hostButton)
    end,
    LayerSwapMini = function(m, S)
        SkinBackground(m, m.bg, SavedAlpha("miniBackground", 55), nil, S)
    end,
    LayerSwapMenu = SkinMenu,
    LayerSwapSettingsMenu = SkinMenu,
    LayerSwapOptions = function()
        SkinLabel(LayerSwapOptionsOpen)
        SkinLabel(LayerSwapOptionsReset)
    end,
}

ns.BackdropSkin({
    addon = "LayerSwap", prefix = "LayerSwap", dbKey = "layerSwapSkin",
    Root = function(f, S)
        local skin = windows[f:GetName()]
        if not skin or done[f] then return end
        done[f] = true
        skin(f, S)
    end,
})

-- Live panel color changes.
ns.OnEllesmereSkin(function(S)
    if not S.OnLooksChanged then return end
    S.OnLooksChanged(function()
        for bg in pairs(backgrounds) do PaintBackground(bg, S) end
    end)
end)
