-------------------------------------------------------------------------------
--  EllesmereUI Spy: gives Spy's windows the EllesmereUI look.
--    options, statistics   EllesmereUI's window (S.Shell)
--    list and alert        flat panel color with a thin border. The alert keeps
--                          the border color of its warning (Kill On Sight,
--                          stealth...), and Spy's Border option keeps working
--  BackdropSkin.lua takes over the backdrops and skins the Blizzard widgets.
--  The list's rows are secure buttons and are never touched: their bar texture
--  and colors stay as set in Spy.
--
--  No file of Spy is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "spySkin",
    name = "EllesmereUI Theme",
    defaults = {
        spySkin = true,
    },
    options = {
        { type = "checkbox", key = "spySkin", label = "Spy",
          tooltip = "Gives Spy's list, alert, statistics and options windows the EllesmereUI style: flat panel color "
              .. "with a thin border, and EllesmereUI buttons, close buttons, checkboxes, dropdowns and scroll bars. "
              .. "The list's bars keep the texture and colors set in Spy. "
              .. "Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

-- A border color with a meaning is kept; white and grey ones become
-- EllesmereUI's border grey (nil).
local function Border(_, r, g, b)
    if math.max(r, g, b) - math.min(r, g, b) < 0.06 then return nil end
    return r, g, b
end

local function SkinOptions(f, S)
    S.Shell(f)
    if f.NineSlice then S.FadeNineSlice(f.NineSlice) end
    if f.Inset then S.Inset(f.Inset) end
    if f.PortraitContainer then f.PortraitContainer:SetAlpha(0) end
    local title = f.TitleContainer and f.TitleContainer.TitleText or f.TitleText
    if title then S.White(title) end
end

local function SkinStats(f, S)
    -- Its backdrop is a frame of its own, on the window's level.
    if f.StatsFrame then f.StatsFrame:Hide() end
    S.Shell(f)
    local title = _G.SpyStatsFrame_Title
    if title then
        title:ClearAllPoints()
        title:SetPoint("TOP", 0, -6)
        S.White(title)
    end
    local close = _G.SpyStatsFrameTopCloseButton
    if close then
        close:ClearAllPoints()
        close:SetPoint("TOPRIGHT", 0, 0)
    end
end

local windows = {
    Spy_MainWindow = function(f, S)
        if f.CloseButton then S.CloseButton(f.CloseButton) end
    end,
    SpyOptionsFrame = SkinOptions,
    SpyStatsFrame = SkinStats,
}
local done = {}

ns.BackdropSkin({
    addon = "Spy", prefix = "Spy", dbKey = "spySkin",
    -- Built while Spy loads, before ZavahTweaks does.
    frames = { "Spy_MainWindow", "Spy_AlertWindow", "SpyStatsFrame" },
    keepBorderless = true, -- Spy's Border option: none
    Border = Border,
    Root = function(f, S)
        local skin = windows[f:GetName()]
        if not skin or done[f] then return end
        done[f] = true
        skin(f, S)
    end,
})

-- The list's background: behind the rows shown, however tall the window is.
-- Only a texture is moved, so this is safe in combat.
local function PaintList(S)
    local window = Spy.MainWindow
    local bg = window and window.Background
    if not bg or not window.Rows then return end
    local first, last = window.Rows[1], window.Rows[window.CurRows or 0]
    bg:SetShown(first ~= nil and last ~= nil)
    if not (first and last) then return end
    bg:SetColorTexture(S.GetPanelColor())
    bg:ClearAllPoints()
    bg:SetPoint("TOPLEFT", first, "TOPLEFT", -2, 1)
    bg:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 2, -1)
end

ns.OnEllesmereSkin(function(S)
    if not ns.db.spySkin or type(Spy) ~= "table" or not Spy.ManageBarsDisplayed then return end
    hooksecurefunc(Spy, "ManageBarsDisplayed", function() PaintList(S) end)
    PaintList(S)
    if S.OnLooksChanged then S.OnLooksChanged(function() PaintList(S) end) end
end)
