-------------------------------------------------------------------------------
--  EllesmereUI flight map: gives the flight master's map (TaxiFrame) the
--  EllesmereUI window look. EllesmereUIBlizzardSkin skins the gossip window
--  but has no pack for TaxiFrame, so the map opens in Blizzard's art.
--
--  How: EllesmereUI's public third-party skin API (EllesmereUI.RegisterSkin,
--  see EllesmereUI/SKINNING_API.md). S.Shell paints the themed backdrop and
--  border, and it fades every texture directly on the frame. On this client
--  the map picture is one of those textures (TaxiFrame.InsetBg, or the
--  global TaxiMap on older layouts), so we keep it at full alpha, including
--  through EllesmereUI's later re-fades. The node buttons and route lines are
--  child frames, so the fade doesn't reach them.
--
--  The skin installs once at login. Turning the option off needs a /reload.
--  EllesmereUI also lists "ZavahTweaks" under Blizzard Skins+ > Window Skins >
--  Third-Party Addons, and turning it off there skips this skin too.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "taxiSkin",
    name = "EllesmereUI Theme",
    defaults = {
        taxiSkin = true,
    },
    options = {
        { type = "checkbox", key = "taxiSkin", label = "Flight map",
          tooltip = "Gives the flight master's map the EllesmereUI window style (backdrop, border, "
              .. "close button, title font). Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

-- Keeps a texture fully visible: S.Shell and EllesmereUI's later re-fades set
-- its alpha to 0, so this sets it back each time.
local function KeepVisible(tex)
    if not tex or not tex.SetAlpha or tex.ztKeepVisible then return end
    tex.ztKeepVisible = true
    local busy = false
    hooksecurefunc(tex, "SetAlpha", function(self, alpha)
        if busy or alpha == 1 then return end
        busy = true
        self:SetAlpha(1)
        busy = false
    end)
    tex:SetAlpha(1)
end

local function SkinTaxi(S)
    local f = _G.TaxiFrame
    if not f or f:IsForbidden() or f.ztSkinned then return end
    f.ztSkinned = true

    local map = f.InsetBg or _G.TaxiMap
    S.Shell(f)
    KeepVisible(map)

    if f.NineSlice then S.FadeNineSlice(f.NineSlice) end
    if f.Inset then S.Inset(f.Inset) end

    local close = f.CloseButton or _G.TaxiCloseButton
    if close then S.CloseButton(close) end

    local title = f.TitleText or (f.TitleContainer and f.TitleContainer.TitleText) or _G.TaxiMerchant
    if title and title.SetFont then
        S.Font(title)
        S.White(title)
    end
end

-- Fires at PLAYER_LOGIN, after our ADDON_LOADED, so ns.db is the saved one.
ns.OnEllesmereSkin(function(S)
    if not ns.db.taxiSkin then return end
    SkinTaxi(S)
end)
