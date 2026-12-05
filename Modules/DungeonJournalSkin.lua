-------------------------------------------------------------------------------
--  EllesmereUI Dungeon Journal: gives Forever Dungeon Journal's windows the
--  EllesmereUI look.
--  BackdropSkin.lua takes over its backdrops and skins the Blizzard widgets.
--  The journal's colors carry meaning, so they are translated instead of all
--  becoming one panel color (Background and Border below):
--    browns and greys    the panel color, lighter for rows, headers and hover
--    selected brown      the panel color tinted with the accent
--    gold                the accent
--    other colors        kept (green = done, item quality, the blue edit mode)
--
--  Each dungeon has its own color theme (FDJ.THEMES), replaced by one neutral
--  theme. The quest pages are dark ink on parchment: the journal's own dark
--  mode already turns them into light text, so it counts as on while this skin
--  is (its saved setting is not changed).
--
--  No file of the journal is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "dungeonJournalSkin",
    name = "EllesmereUI Theme",
    defaults = {
        dungeonJournalSkin = true,
    },
    options = {
        { type = "checkbox", key = "dungeonJournalSkin", label = "Forever Dungeon Journal",
          tooltip = "Gives Forever Dungeon Journal's windows the EllesmereUI style: flat panel color with a thin "
              .. "border in place of the parchment and the dungeon colors, and EllesmereUI buttons, close buttons, "
              .. "checkboxes and scroll bars. The journal's dark mode is always on with it. "
              .. "Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

-------------------------------------------------------------------------------
--  Color translation
-------------------------------------------------------------------------------
local function Luminance(r, g, b)
    return 0.299 * r + 0.587 * g + 0.114 * b
end

local function IsNeutral(r, g, b)
    return math.max(r, g, b) - math.min(r, g, b) < 0.06
end

local function IsWarm(r, g, b)
    return r >= g and g >= b
end

-- pr, pg, pb: EllesmereUI's panel color.
local function Background(S, r, g, b, pr, pg, pb)
    local neutral, warm = IsNeutral(r, g, b), IsWarm(r, g, b)
    if not neutral and not warm then return r, g, b end
    local lum = Luminance(r, g, b)
    if lum > 0.95 then return pr, pg, pb end -- never colored by the journal
    if lum >= 0.4 then
        if r - b > 0.5 then return S.GetAccentColor() end
        return r, g, b -- a parchment note, with dark text on it
    end
    if r - b > 0.3 then
        local ar, ag, ab = S.GetAccentColor()
        return pr + (ar - pr) * 0.25, pg + (ag - pg) * 0.25, pb + (ab - pb) * 0.25
    end
    local lift = math.max(0, lum - 0.05) * 0.5
    return pr + lift, pg + lift, pb + lift
end

-- nil: EllesmereUI's border grey.
local function Border(S, r, g, b)
    if IsNeutral(r, g, b) then return nil end
    if not IsWarm(r, g, b) then return r, g, b end
    if r <= 0.8 or r - b <= 0.3 then return nil end
    if g > r * 0.65 then return S.GetAccentColor() end
    return r, g, b -- red, or a legendary's orange
end

-------------------------------------------------------------------------------
--  The journal's themes. Read by the journal as backdrop colors (translated
--  above) and text colors. Its dark mode repaints the same tables, so they are
--  written again every time it would.
-------------------------------------------------------------------------------
local THEME = {
    frame       = { 0.04, 0.04, 0.04, 0.99 },
    content     = { 0.05, 0.05, 0.05, 0.90 },
    border      = { 0.30, 0.30, 0.30, 1 },
    header      = { 0.11, 0.11, 0.11, 0.94 },
    left        = { 0.05, 0.05, 0.05, 0.94 },
    right       = { 0.05, 0.05, 0.05, 0.94 },
    row         = { 0.10, 0.10, 0.10, 0.92 },
    rowSelected = { 0.43, 0.23, 0.07, 0.95 }, -- the accent tint
    lootRow     = { 0.10, 0.10, 0.10, 0.94 },
    title       = { 1, 1, 1 },
    text        = { 0.90, 0.90, 0.90 },
    muted       = { 0.65, 0.65, 0.65 },
}

local function WriteThemes(FDJ)
    for _, theme in pairs(FDJ.THEMES) do
        for key, color in pairs(THEME) do theme[key] = color end
    end
end

-------------------------------------------------------------------------------
--  Art the journal draws as textures, repainted on every theme change
-------------------------------------------------------------------------------
local HIDDEN = {
    "homeParchment", "contentParchment", "headerParchment", "leftParchment", "rightParchment",
    "questLeftParchment", "questRightParchment", "questParchment", "atmosphere",
}
local LINES = { "topStripLine", "topStripBottomLine", "homeLine" }

local function FlattenArt(frame)
    if not frame then return end
    for _, key in ipairs(HIDDEN) do
        if frame[key] then frame[key]:SetAlpha(0) end
    end
    for _, edge in ipairs(frame.questInsetEdges or {}) do edge:SetAlpha(0) end
    for _, key in ipairs(LINES) do
        if frame[key] then frame[key]:SetColorTexture(0.2, 0.2, 0.2, 1) end
    end
    if frame.topStrip then frame.topStrip:SetColorTexture(0, 0, 0, 0.25) end
end

-------------------------------------------------------------------------------
--  Install
-------------------------------------------------------------------------------
local done = {}
local windows = {
    ForeverDungeonJournalFrame = function(f, S)
        if f.mainTitle then S.White(f.mainTitle) end
        if f.homeTitle then S.White(f.homeTitle) end
        if f.prevDungeonButton then S.PageButton(f.prevDungeonButton, "<") end
        if f.nextDungeonButton then S.PageButton(f.nextDungeonButton, ">") end
    end,
    ForeverDungeonJournalSettings = function(f)
        -- A copy of the game's own options window border.
        if f.fdjNine then f.fdjNine:SetAlpha(0) end
    end,
}

local labels = setmetatable({}, { __mode = "k" })

ns.BackdropSkin({
    addon = "ForeverDungeonJournal", prefix = "ForeverDungeonJournal", dbKey = "dungeonJournalSkin",
    Background = Background,
    Border = Border,
    Root = function(f, S)
        local skin = windows[f:GetName()]
        if not skin or done[f] then return end
        done[f] = true
        skin(f, S)
    end,
    Visit = function(f, S)
        if labels[f] or not f:IsObjectType("Button") or f:IsProtected() then return end
        if f.Left and f.Middle and f.Right then
            labels[f] = true
            S.StateButtonLabel(f)
        end
    end,
})

ns.OnEllesmereSkin(function()
    local FDJ = _G.ForeverDungeonJournal_NS
    if not ns.db.dungeonJournalSkin or type(FDJ) ~= "table" then return end
    if type(FDJ.THEMES) ~= "table" or not FDJ.ApplyDarkMode then return end

    FDJ.IsDarkMode = function() return true end
    FDJ.DarkModeThemes = function() WriteThemes(FDJ) end
    hooksecurefunc(FDJ, "ApplyDarkMode", FlattenArt)
    if FDJ.ApplyDarkHome then hooksecurefunc(FDJ, "ApplyDarkHome", FlattenArt) end
    WriteThemes(FDJ)
    -- The journal builds its window at login too: repaint it if it came first.
    if FDJ.RefreshLook then FDJ.RefreshLook() end
end)
