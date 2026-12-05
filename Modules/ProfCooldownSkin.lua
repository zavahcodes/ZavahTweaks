-------------------------------------------------------------------------------
--  EllesmereUI Profession Cooldown Tracker: gives Profession Cooldown Tracker
--  Forever's windows the EllesmereUI look.
--    cooldown window   flat panel color with a thin border; its Background
--                      opacity and Show window border options keep working.
--                      White title, icons squared with a 1px border
--    options window    the same panel, white headings, EllesmereUI buttons,
--                      close button, checkboxes, input boxes and scroll bar
--    sliders           a thin track and the accent thumb in place of
--                      Blizzard's slider bar
--    radio buttons     stay round (a square box would crop their art), with
--                      the dot in the accent color
--  BackdropSkin.lua takes over the backdrops and skins the Blizzard widgets.
--
--  No file of the addon is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "profCooldownSkin",
    name = "EllesmereUI Theme",
    defaults = {
        profCooldownSkin = true,
    },
    options = {
        { type = "checkbox", key = "profCooldownSkin", label = "Profession Cooldown Tracker Forever",
          tooltip = "Gives Profession Cooldown Tracker Forever's cooldown and options windows the EllesmereUI style: "
              .. "flat panel color with a thin border, white titles, squared icons, and EllesmereUI buttons, "
              .. "close button, checkboxes, input boxes, sliders and scroll bar. Its background opacity and "
              .. "border options keep working. Needs EllesmereUI Blizzard Skin. "
              .. "Turning it off takes effect after /reload." },
    },
})

local MAIN, OPTIONS = "ProfessionCooldownTrackerForeverFrame", "ProfessionCooldownTrackerForeverOptions"
local TRACK_H = 4

local done = setmetatable({}, { __mode = "k" })

-- UIRadioButtonTemplate: a 16px check button (checkboxes here are 22px).
local function IsRadio(f)
    return f:IsObjectType("CheckButton") and f:GetCheckedTexture() ~= nil and (f:GetWidth() or 0) < 20
end

local function SkinRadio(f, S)
    local dot = f:GetCheckedTexture()
    dot:SetDesaturated(true)
    dot:SetVertexColor(S.GetAccentColor())
    if S.OnLooksChanged then
        S.OnLooksChanged(function() dot:SetVertexColor(S.GetAccentColor()) end)
    end
end

-- Blizzard's slider bar is the slider's own backdrop: cleared (a cleared
-- backdrop stays cleared) and replaced by a thin track under the thumb,
-- which BackdropSkin already paints in the accent color.
local function SkinSlider(f)
    f:SetBackdrop(nil)
    local track = f:CreateTexture(nil, "BACKGROUND")
    track:SetColorTexture(0.02, 0.02, 0.02, 1)
    track:SetHeight(TRACK_H)
    track:SetPoint("LEFT", 0, 0)
    track:SetPoint("RIGHT", 0, 0)
    local edge = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    edge:SetColorTexture(0.25, 0.25, 0.25, 1)
    edge:SetPoint("TOPLEFT", track, "TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 1, -1)
end

-- Gold headings and titles (GameFontNormal / GameFontNormalLarge) go white,
-- as EllesmereUI's windows have them.
local function WhiteHeadings(frame, S)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:IsObjectType("FontString") then
            local font = region:GetFontObject()
            if font == GameFontNormal or font == GameFontNormalLarge then S.White(region) end
        end
    end
end

local windows = {
    [MAIN] = function(f, S)
        -- The window's own copy of GameFontNormal, used only by its title.
        local titleFont = _G.ProfessionCooldownTrackerForeverFontTitle
        if titleFont then titleFont:SetTextColor(1, 1, 1) end
    end,
    [OPTIONS] = WhiteHeadings,
}

ns.BackdropSkin({
    addon = "ProfessionCooldownTrackerForever", prefix = "ProfessionCooldownTrackerForever",
    dbKey = "profCooldownSkin",
    -- Both windows are built while the addon loads, before ZavahTweaks does.
    frames = { MAIN, OPTIONS },
    Skip = IsRadio, -- styled in Visit
    Root = function(f, S)
        local skin = windows[f:GetName()]
        if not skin or done[f] then return end
        done[f] = true
        skin(f, S)
    end,
    Visit = function(f, S)
        if done[f] or f:IsProtected() then return end
        if IsRadio(f) then
            done[f] = true
            SkinRadio(f, S)
        elseif f:IsObjectType("Slider") and f.GetBackdrop and f:GetBackdrop() then
            done[f] = true
            SkinSlider(f)
        elseif f.icon and f.icon.IsObjectType and f.icon:IsObjectType("Texture") then
            -- Rows of both lists: spell or item icon, squared with a 1px border.
            done[f] = true
            S.SquareIcon(f.icon, f)
        end
    end,
})
