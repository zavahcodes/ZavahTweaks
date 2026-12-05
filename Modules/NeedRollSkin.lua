-------------------------------------------------------------------------------
--  EllesmereUI NeedRoll: gives NeedRoll's window the EllesmereUI look.
--  NeedRoll draws its own window in four styles (Native, Modern, Dark,
--  ElvUI) and keeps its theme code private, so another addon can't add a
--  style to it. Its Native style, though, is built from Blizzard templates,
--  and those EllesmereUI's third-party skin API knows how to paint:
--    window   ButtonFrameTemplate          -> S.Shell, S.CloseButton
--    tabs     PanelTopTabButtonTemplate    -> S.Tab
--    search   SearchBoxTemplate            -> S.EditBox
--    panes    InsetFrameTemplate+parchment -> S.Inset, S.Panel
--    buttons  UIPanelButtonTemplate        -> S.Button
--    checks   UICheckButtonTemplate        -> S.Checkbox
--  NeedRoll's own drawn parts (rows, cards, scroll lines, text colors) stay
--  as NeedRoll draws them. The other three styles are left alone.
--
--  NeedRoll builds its window the first time it opens (and a new one when
--  its style changes), and some panes only when their tab is first shown.
--  So we wait for the Native window to be created, then look through it each
--  time it opens or a tab/top-bar button is clicked. Every primitive is
--  idempotent, and frames already skinned are skipped.
--
--  Nothing in NeedRoll is modified. The skin installs at login; turning the
--  option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "needRollSkin",
    name = "EllesmereUI Theme",
    defaults = {
        needRollSkin = true,
    },
    options = {
        { type = "checkbox", key = "needRollSkin", label = "NeedRoll",
          tooltip = "Gives NeedRoll's window the EllesmereUI style (backdrop, border, close button, tabs, "
              .. "search box, panes, buttons). Works on NeedRoll's Native style (NeedRoll Settings > Style). "
              .. "Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

local WINDOW_NAME = "NeedRollNativeFrame"
local MAX_DEPTH = 8 -- how deep under the window widgets are looked for

local S          -- EllesmereUI's skin API, once its callback has run
local window     -- NeedRoll's Native window, once created
local skinned = setmetatable({}, { __mode = "k" })
local rescanQueued = false

local Rescan, QueueRescan -- defined below; skinned buttons call them on click

-------------------------------------------------------------------------------
--  Widgets, told apart by the keys their Blizzard template gives them
-------------------------------------------------------------------------------
local function IsTab(f)
    return f.LeftActive and f.Text and f:IsObjectType("Button")
end

local function IsSearchBox(f)
    return f.Instructions and f.searchIcon and f:IsObjectType("EditBox")
end

local function IsPanelButton(f)
    return f.Left and f.Middle and f.Right and f:IsObjectType("Button")
        and not f:IsObjectType("CheckButton") and not f.LeftActive
end

local function IsCheckbox(f)
    return f:IsObjectType("CheckButton") and f.GetCheckedTexture and f:GetCheckedTexture()
end

-- An InsetFrameTemplate pane (Theme:CreatePanel's native path): NineSlice and
-- Bg, with NeedRoll's parchment tile on top. Not the window itself.
local function IsPane(f)
    return f ~= window and f.NineSlice and f.Bg and not f.CloseButton
end

-- A click that may build a pane NeedRoll makes on first show (tabs, Settings).
-- The hook runs right after NeedRoll's own OnClick has built the pane, so
-- it is skinned before it is drawn; the next-frame pass catches anything
-- NeedRoll builds a frame later.
local function RescanOnClick(button)
    button:HookScript("OnClick", function()
        Rescan()
        QueueRescan()
    end)
end

-- NeedRoll switches tabs itself (tab:SetActive, PanelTemplates_SelectTab)
-- without the parent's selectedTab EllesmereUI reads, so S.Tab can't tell
-- which one is selected. Tell it on every switch, so the active tab gets
-- EllesmereUI's accent underline. S.SetTabSelection is apiVersion 2.
local function TrackTabSelection(tab)
    if not S.SetTabSelection or type(tab.SetActive) ~= "function" then return end
    hooksecurefunc(tab, "SetActive", function(self, on)
        S.SetTabSelection(self, on and true or false)
    end)
    S.SetTabSelection(tab, tab.active and true or false)
end

local function SkinPane(pane)
    S.Inset(pane)
    local parchment = pane.parchment
    -- Theme:Unframe hides a pane's backdrop when it is drawn inside another
    -- pane; that one gets no box of its own here either.
    local unframed = parchment and not parchment:IsShown()
    if parchment then parchment:SetAlpha(0) end
    if not unframed then S.Panel(pane, { inset = true }) end
end

local function SkinWidget(f)
    if IsTab(f) then
        S.Tab(f)
        TrackTabSelection(f)
        RescanOnClick(f)
    elseif IsSearchBox(f) then
        S.EditBox(f, { padInput = true })
        -- Settings and the other top-bar buttons share the search box's row.
        local row = f:GetParent()
        for _, child in ipairs({ row:GetChildren() }) do
            if child ~= f and child:IsObjectType("Button") then RescanOnClick(child) end
        end
    elseif IsCheckbox(f) then
        S.Checkbox(f)
    elseif IsPanelButton(f) then
        S.Button(f)
    elseif IsPane(f) then
        SkinPane(f)
    else
        return
    end
    skinned[f] = true
end

local function Walk(frame, depth)
    for _, child in ipairs({ frame:GetChildren() }) do
        if not child:IsForbidden() then
            if not skinned[child] then SkinWidget(child) end
            if depth < MAX_DEPTH then Walk(child, depth + 1) end
        end
    end
end

function Rescan()
    rescanQueued = false
    if window then Walk(window, 1) end
end

-- On the next frame: NeedRoll fills its window (or a new pane) right after
-- the call that brought us here, and several clicks in one frame scan once.
function QueueRescan()
    if rescanQueued then return end
    rescanQueued = true
    C_Timer.After(0, Rescan)
end

-------------------------------------------------------------------------------
--  The window itself
-------------------------------------------------------------------------------
-- NeedRoll centres its own "NeedRoll" name beside an icon over the title bar
-- (the template's title is emptied). Re-font it and the template's.
local function SkinTitle(f)
    local bar = f.TitleContainer or f
    local templateTitle = bar.TitleText or f.TitleText
    if templateTitle then S.Font(templateTitle); S.White(templateTitle) end
    for _, holder in ipairs({ bar:GetChildren() }) do
        for _, region in ipairs({ holder:GetRegions() }) do
            if region:IsObjectType("FontString") and region:GetText() == "NeedRoll" then
                S.Font(region)
                S.White(region)
            end
        end
    end
end

local function SkinWindow(f)
    S.Shell(f)
    if f.NineSlice then S.FadeNineSlice(f.NineSlice) end
    if f.CloseButton then S.CloseButton(f.CloseButton) end
    SkinTitle(f)
    skinned[f] = true
end

-- Skinned in OnShow itself, not a frame later: NeedRoll builds the whole
-- window (UI:Build) before it calls Show, so its contents are there, and
-- painting them before the first frame is drawn avoids a flash of the
-- stock look.
local function OnWindowShow(f)
    if not skinned[f] then SkinWindow(f) end
    Rescan()
end

local function Attach(f)
    if window or not f or f:IsForbidden() then return end
    window = f
    f:HookScript("OnShow", OnWindowShow)
    if f:IsShown() then OnWindowShow(f) end
end

ns.OnEllesmereSkin(function(skin)
    if not ns.db.needRollSkin then return end
    if not (C_AddOns and C_AddOns.IsAddOnLoaded("NeedRoll")) then return end
    S = skin
    if _G[WINDOW_NAME] then
        Attach(_G[WINDOW_NAME])
        return
    end
    -- NeedRoll makes its window the first time it opens, or when its style
    -- is switched to Native. Watch for that one name; afterwards this hook
    -- returns at once.
    hooksecurefunc("CreateFrame", function(_, name)
        if window or name ~= WINDOW_NAME then return end
        Attach(_G[WINDOW_NAME])
    end)
end)
