-------------------------------------------------------------------------------
--  EllesmereUI Auctionator: gives Auctionator's auction house tabs the look
--  EllesmereUI gives the rest of the auction house.
--
--  EllesmereUI skins AuctionHouseFrame itself but knows nothing of what
--  Auctionator adds to it:
--    tabs          Shopping, Selling, Cancelling, Auctionator (LibAHTab) ->
--                  house tabs, chained after Buy / Sell / Auctions with the
--                  same 1px gap and height, and the accent underline on the
--                  one that is open
--    tab panels    the auction house's art insets -> stripped into the shell
--    dialogs       item, import/export, item history, buy confirmation ->
--                  flat panel with a thin border
--    widgets       buttons, input boxes (money ones too), checkboxes,
--                  dropdowns, scroll bars, close buttons, the small tabs
--    lists         the click-to-sort header bar of the auction house lists
--    bag items     the Selling tab's item slots -> house item slots
--  Rows, their stripes and highlights stay Auctionator's, as EllesmereUI
--  leaves the auction house's own rows.
--
--  Opening an Auctionator tab leaves the auction house with no display mode,
--  so EllesmereUI keeps the last Blizzard tab underlined and its category
--  column's wash and divider in place: both are put right while one is open.
--
--  No file of Auctionator is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "auctionatorSkin",
    name = "EllesmereUI Theme",
    defaults = {
        auctionatorSkin = true,
    },
    options = {
        { type = "checkbox", key = "auctionatorSkin", label = "Auctionator",
          tooltip = "Gives Auctionator's auction house tabs (Shopping, Selling, Cancelling, Auctionator) the "
              .. "EllesmereUI style of the rest of the auction house: house tabs, flat panels and dialogs, "
              .. "EllesmereUI buttons, input boxes, checkboxes, dropdowns, scroll bars and list headers. "
              .. "Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

local MAX_DEPTH = 12  -- how deep under a tab panel widgets are looked for
local TAB_TRIM_H = 2  -- EllesmereUI's bottom tabs run this much shorter

-------------------------------------------------------------------------------
--  Telling Blizzard templates apart by the keys they give their frames
-------------------------------------------------------------------------------
local function HasSides(f)
    return f.Left and f.Right and (f.Middle or f.Mid)
end

-- The money input boxes name their sides globally (<name>Left...).
local function NamedSides(f)
    local name = f:GetName()
    if not name then return nil end
    local left, mid, right = _G[name .. "Left"], _G[name .. "Middle"], _G[name .. "Right"]
    if left and mid and right then return left, mid, right end
end

-- UIPanelCloseButton(NoScripts) has no keys of its own: tell it by its art.
local function IsCloseButton(f)
    if HasSides(f) then return false end
    local tex = f:GetNormalTexture()
    if not tex then return false end
    local atlas = tex.GetAtlas and tex:GetAtlas()
    if atlas and atlas:find("RedButton%-Exit") then return true end
    local file = tex:GetTexture()
    return type(file) == "string" and file:find("MinimizeButton") ~= nil
end

-- PanelTabButtonTemplate / PanelTopTabButtonTemplate.
local function IsTab(f)
    return (f.LeftActive or f.MiddleActive) and HasSides(f)
end

-- A ScrollBox: its rows pool and are Auctionator's, so it is not walked.
local function IsScrollBox(f)
    return f.ScrollTarget and f.GetDataProvider
end

local function IsResultsListing(f)
    return f.HeaderContainer and f.ScrollArea and f.InitializeTable
end

-------------------------------------------------------------------------------
--  Skin
-------------------------------------------------------------------------------
local S
local skinned = setmetatable({}, { __mode = "k" }) -- frame -> "widget" or "panel"
local watched = setmetatable({}, { __mode = "k" }) -- frames already hooked

local Scan -- forward

local queued = setmetatable({}, { __mode = "k" })
local function QueueScan(root)
    if queued[root] then return end
    queued[root] = true
    C_Timer.After(0, function()
        queued[root] = nil
        Scan(root)
    end)
end

-- Panels and dialogs fill in their widgets when they first show.
local function Watch(f)
    if watched[f] then return end
    watched[f] = true
    f:HookScript("OnShow", function(self) QueueScan(self) end)
end

local function HeaderBar(listing)
    if listing.HeaderContainer then S.SortHeaderBar(listing) end
end

local function SkinEditBox(f, left, mid, right)
    S.EditBox(f)
    if left then
        left:SetAlpha(0); mid:SetAlpha(0); right:SetAlpha(0)
    end
    -- SearchBoxTemplate's magnifier is content, not box art.
    if f.searchIcon then f.searchIcon:SetAlpha(1) end
end

-- Every texture under a frame, the thumb (and the strip on it) left alone.
local function FadeDeep(frame, keep)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:IsObjectType("Texture") then region:SetAlpha(0) end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= keep and not child:IsForbidden() then FadeDeep(child, keep) end
    end
end

-- S.ScrollBar fades the track and the arrows and draws the thin strip on the
-- thumb. WowTrimScrollBar also has its trim (the dark trough with ornate
-- caps) on the bar itself and a background child: those go too. The arrows
-- stay clickable, only unseen.
local function SkinScrollBar(sb)
    S.ScrollBar(sb)
    local thumb = (sb.Track and sb.Track.Thumb) or (sb.GetThumb and sb:GetThumb())
    FadeDeep(sb, thumb)
end

-- Returns true for a widget: what is inside it is EllesmereUI's then.
local function SkinFrame(f)
    if skinned[f] then return skinned[f] == "widget" end

    if f:IsObjectType("Button") then
        if IsTab(f) then
            S.Tab(f)
        elseif f.SetupMenu then
            S.Dropdown(f)
        elseif IsCloseButton(f) then
            S.CloseButton(f)
        elseif HasSides(f) then
            S.Button(f)
            S.StateButtonLabel(f)
        elseif f.SelectedTexture and f.HighlightTexture and f.NormalTexture and f.Text then
            -- AuctionCategoryButtonTemplate (the Selling tab's group titles).
            S.Button(f)
            S.White(f.Text)
        else
            return false
        end
        skinned[f] = "widget"
        return true
    end

    if f:IsObjectType("EditBox") then
        if HasSides(f) then
            SkinEditBox(f)
        else
            local left, mid, right = NamedSides(f)
            if not left then return false end
            SkinEditBox(f, left, mid, right)
        end
        skinned[f] = "widget"
        return true
    end

    if f:IsObjectType("CheckButton") then
        -- UIRadioButtonTemplate is 16px: radio buttons keep their round art.
        if not f:GetCheckedTexture() or (f:GetWidth() or 0) < 20 then return false end
        S.Checkbox(f)
        skinned[f] = "widget"
        return true
    end

    if f.Track and (f.Back or f.Forward) then
        SkinScrollBar(f) -- WowTrimScrollBar
        skinned[f] = "widget"
        return true
    end

    if IsResultsListing(f) then
        if f.isInitialized then HeaderBar(f) end
        return false -- the header bar is redone by the mixin hooks; still walked
    end

    if f.layoutType == "InsetFrameTemplate" and f.NineSlice then
        S.Inset(f) -- AuctionatorInset(Dark)Template: the auction house's art
        Watch(f)
    elseif f.Bg and f.Border and f.Border.layoutType then
        -- AuctionatorSimplePanelTemplate: rock background in a gold frame.
        S.Panel(f)
        S.FadeNineSlice(f.Border)
        Watch(f)
    elseif f.layoutType == "Dialog" and f.NineSlice then
        -- AuctionatorConfirmationDialogTemplate.
        S.Panel(f)
        S.FadeNineSlice(f.NineSlice)
        Watch(f)
    else
        return false
    end
    skinned[f] = "panel"
    return false
end

local function Walk(frame, depth)
    for _, child in ipairs({ frame:GetChildren() }) do
        if not child:IsForbidden() then
            local widget = SkinFrame(child)
            if not widget and not IsScrollBox(child) and depth < MAX_DEPTH then
                Walk(child, depth + 1)
            end
        end
    end
end

function Scan(root)
    if not S or root:IsForbidden() then return end
    SkinFrame(root)
    Walk(root, 1)
end

-------------------------------------------------------------------------------
--  Tabs
-------------------------------------------------------------------------------
local LibAHTab = LibStub and LibStub("LibAHTab-1-0", true)

local function LibTabs()
    local state = LibAHTab and LibAHTab.internalState
    return state and state.Tabs or {}
end

-- EllesmereUI's zone lines: a wash over the results and a divider at the
-- category column's right edge, on a frame of its own whose textures are
-- anchored to the column. Found by that anchor.
local railHost
local function FindRailHost()
    if railHost then return railHost end
    local ah = AuctionHouseFrame
    local cats = ah and ah.CategoriesList
    if not cats then return end
    for _, host in ipairs({ ah:GetChildren() }) do
        if not host:IsForbidden() and not host:GetName() then
            for _, sub in ipairs({ host:GetChildren() }) do
                if not sub:IsForbidden() then
                    for _, region in ipairs({ sub:GetRegions() }) do
                        if region:IsObjectType("Texture") and region:GetNumPoints() > 0 then
                            local _, relativeTo = region:GetPoint(1)
                            if relativeTo == cats then
                                railHost = sub
                                return sub
                            end
                        end
                    end
                end
            end
        end
    end
end

local function SyncTabs()
    if not S.SetTabSelection then return end
    local open = false
    for _, tab in ipairs(LibTabs()) do
        local selected = tab.frameRef ~= nil and tab.frameRef:IsShown()
        S.SetTabSelection(tab, selected and true or false)
        open = open or selected
    end
    if not open then return end
    -- The auction house has no display mode now: EllesmereUI's own sync
    -- stops early and would leave its last tab lit.
    for _, tab in ipairs(AuctionHouseFrame.Tabs or {}) do
        S.SetTabSelection(tab, false)
    end
    local rail = FindRailHost()
    if rail then rail:Hide() end -- EllesmereUI shows it again on a Blizzard tab
end

local function PixelGap(tab)
    local PP = EllesmereUI and EllesmereUI.PP
    local scale = tab:GetEffectiveScale()
    if PP and PP.perfect and scale and scale > 0.1 and scale < 10 then
        return PP.perfect / scale
    end
    return 1
end

local tabsDone = setmetatable({}, { __mode = "k" })
local function SkinTabs()
    local blizzard = AuctionHouseFrame.Tabs
    local prev = blizzard and blizzard[#blizzard]
    for _, tab in ipairs(LibTabs()) do
        if not tabsDone[tab] then
            tabsDone[tab] = true
            S.Tab(tab)
            local h = tab:GetHeight()
            if h and h > TAB_TRIM_H then tab:SetHeight(h - TAB_TRIM_H) end
        end
        -- One row with Blizzard's tabs, laid out as EllesmereUI lays out those.
        if prev then
            tab:ClearAllPoints()
            tab:SetPoint("LEFT", prev, "RIGHT", PixelGap(tab), 0)
        end
        prev = tab
    end
    SyncTabs()
end

-------------------------------------------------------------------------------
--  Install
-------------------------------------------------------------------------------
local hooked = false
local function HookAuctionHouse()
    if hooked or not AuctionHouseFrame then return end
    hooked = true
    if LibAHTab and LibAHTab.SetSelected then
        hooksecurefunc(LibAHTab, "SetSelected", SyncTabs)
    end
    hooksecurefunc(AuctionHouseFrame, "SetDisplayMode", SyncTabs)
end

-- Auctionator builds its tabs when the auction house first shows (later
-- still if TSM shrank the window), so this tries again for a few moments.
local function Setup(tries)
    if not AuctionHouseFrame then return end
    HookAuctionHouse()
    local container = _G.AuctionatorAHTabsContainer
    if not (container and container.Tabs and #container.Tabs > 0) then
        if tries > 0 and AuctionHouseFrame:IsShown() then
            C_Timer.After(0.1, function() Setup(tries - 1) end)
        end
        return
    end
    SkinTabs()
    for _, tab in ipairs(container.Tabs) do
        local panel = tab.frameRef
        if panel and not panel:IsForbidden() then
            Watch(panel)
            if not watched[tab] then
                watched[tab] = true
                panel:HookScript("OnShow", SyncTabs)
            end
            Scan(panel)
        end
    end
end

ns.OnEllesmereSkin(function(skin)
    if not ns.db.auctionatorSkin then return end
    if not (C_AddOns and C_AddOns.IsAddOnLoaded("Auctionator")) then return end
    S = skin

    -- Mixins are copied into each frame Auctionator makes, all of them after
    -- login (the auction house's first opening): hooking the mixin tables
    -- here reaches every one.
    local listing = _G.AuctionatorResultsListingMixin
    if listing and listing.InitializeTable then
        hooksecurefunc(listing, "InitializeTable", function(self)
            HeaderBar(self)
            if not watched[self] then
                watched[self] = true
                -- The bar measures the list: redo it once it has a size.
                self:HookScript("OnShow", function(l)
                    C_Timer.After(0, function() HeaderBar(l) end)
                end)
            end
        end)
        if listing.UpdateDimensionsForHiding then
            hooksecurefunc(listing, "UpdateDimensionsForHiding", HeaderBar)
        end
    end

    local item = _G.AuctionatorGroupsViewItemMixin
    if item and item.SetItemInfo then
        hooksecurefunc(item, "SetItemInfo", function(self)
            if self.EmptySlot then self.EmptySlot:SetAlpha(0) end
            -- Again on every fill: Auctionator colors the quality ring by hand.
            if S.ItemButton then
                S.ItemButton(self, { icon = self.Icon })
            elseif self.Icon then
                S.SquareIcon(self.Icon, self, true)
            end
        end)
    end

    local events = CreateFrame("Frame")
    events:RegisterEvent("AUCTION_HOUSE_SHOW")
    events:SetScript("OnEvent", function()
        C_Timer.After(0, function() Setup(20) end)
    end)
end)
