-------------------------------------------------------------------------------
--  ZavahTweaks: EllesmereUI look for addons built from backdrop windows.
--  Shared by the TrueSpy, Trinket Menu, LayerSwap, Dungeon Journal, Spy and
--  Profession Cooldown Tracker skins
--  (Modules/*Skin.lua).
--
--  Such addons keep their code private and paint every window as a
--  BackdropTemplate frame through frame:SetBackdrop, SetBackdropColor and
--  SetBackdropBorderColor, often again and again (opacity, accents, their
--  own themes, hiding the border). S.Shell / S.Panel would fade every
--  texture on the frame and paint a fixed backdrop, breaking those. So we
--  take over the three backdrop calls on the addon's frames instead:
--    art         flat (WHITE8X8 fill, 1px edge)
--    background  EllesmereUI's panel color, at the alpha the addon asks for
--    border      EllesmereUI's window border grey, at the addon's alpha
--  A backdrop the addon clears (SetBackdrop(nil)) stays cleared. The Blizzard
--  widgets inside get the skin API's primitives:
--    UIPanelButtonTemplate -> S.Button     UIPanelCloseButton -> S.CloseButton
--    UICheckButtonTemplate -> a flat box   InputBoxTemplate   -> S.EditBox
--                             like S.Checkbox's, at the stock art's size (SkinCheckbox)
--    scroll frames         -> S.ScrollBar, or SkinOldScrollBar
--    dropdown buttons      -> S.Dropdown
--    horizontal sliders    -> a flat thumb in the accent color
--  Secure frames (click-to-target rows, secure item buttons and their
--  secure lists) are never touched; widget skins wait for the end of combat.
--
--  The addon builds its windows late, so a CreateFrame hook notes every
--  frame whose name starts with the addon's prefix, and frames made inside
--  one already seen. Named backdrop frames are taken over at once, so the
--  addon's very next paint is already ours; everything else is found by
--  looking through those frames on the next frame and whenever one shows.
--
--  ns.BackdropSkin{ addon = "TrueSpy", prefix = "TrueSpy", dbKey = "trueSpySkin" }
--    addon   folder name; nothing is installed unless it is loaded (list it
--            in the .toc's OptionalDeps so it loads first)
--    prefix  start of the global names of its frames
--    dbKey   the module's on/off setting (turning it off needs a /reload)
--    Visit   optional fn(frame, S) for the module's own extras, called for
--            every frame found under the addon's windows, protected ones
--            included (touch only their textures)
--    Root    optional fn(frame, S), called on every scan for each of the
--            addon's named frames, once built (may run again: skin once)
--    frames  optional list of global names of windows the addon builds while it
--            loads, before the CreateFrame hook exists
--    keepBorderless   true: a backdrop without a border gets none here either
--    Skip    optional fn(frame) -> true to leave a Blizzard widget unskinned
--            (the module styles it itself in Visit)
--    Background, Border   optional, for addons whose colors carry meaning.
--            fn(S, r, g, b, panelR, panelG, panelB) gets the color the addon
--            asked for and returns the one to paint; nil = the usual one
-------------------------------------------------------------------------------
local _, ns = ...

local MAX_DEPTH = 8 -- how deep under a window widgets are looked for
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FLAT = {
    bgFile = WHITE, edgeFile = WHITE, edgeSize = 1,
    insets = { left = 0, right = 0, top = 0, bottom = 0 },
}
-- For a backdrop that is only a border: a fill would cover what it frames.
local FLAT_EDGE = { edgeFile = WHITE, edgeSize = 1 }
local FLAT_FILL = { bgFile = WHITE }

-- Some addons show an icon as a frame's backdrop: that one is left alone.
local function IsIcon(art)
    return type(art.bgFile) == "string" and art.bgFile:lower():find("interface[\\/]icons") ~= nil
end
-- EllesmereUI's window border (EllesmereUIBlizzardSkin's Theme.brd*); the
-- skin API has no getter for it.
local BORDER_R, BORDER_G, BORDER_B = 0.2, 0.2, 0.2
-- EllesmereUI's default panel color, until S can be asked.
local PANEL_R, PANEL_G, PANEL_B = 0.08, 0.08, 0.08

-- Whether a frame is safe to touch: canaccesstable says no for forbidden
-- tables on clients that have it.
local canaccesstable = canaccesstable
local function Accessible(t)
    return not canaccesstable or canaccesstable(t)
end

-- Secure templates (SecureActionButtonTemplate, SecureHandler*) are
-- explicitly protected. A window merely holding secure children is only
-- implicitly protected, and is still skinned.
local function ExplicitlyProtected(f)
    local _, explicit = f:IsProtected()
    return explicit == true
end

local function HasSides(f)
    return f.Left and f.Middle and f.Right
end

-- UIPanelCloseButton has no keys of its own: tell it by its art.
local function IsCloseButton(f)
    if not f:IsObjectType("Button") or HasSides(f) then return false end
    local tex = f:GetNormalTexture()
    if not tex then return false end
    local atlas = tex.GetAtlas and tex:GetAtlas()
    if atlas and atlas:find("RedButton%-Exit") then return true end
    local file = tex:GetTexture()
    return type(file) == "string" and file:find("MinimizeButton") ~= nil
end

-- UICheckButtonTemplate's frame is 32px, but its art draws a much smaller
-- box; addons stack them closer than 32px. S.Checkbox paints the box over
-- nearly the whole frame, so stacked boxes overlap. This draws the same
-- flat box (near-black fill, 1px grey border, as S.Checkbox) at the size of
-- the stock art instead, and tints the check in EllesmereUI's accent.
local CHECK_BOX = 18          -- the stock art's box, in a 32px frame
local CHECK_BORDER = 0.25     -- S.Checkbox's border grey
local function Edge(parent, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:SetColorTexture(CHECK_BORDER, CHECK_BORDER, CHECK_BORDER, 1)
    return t
end

local function SkinCheckbox(cb, S)
    local width = cb:GetWidth()
    if not width or width <= 0 then width = 32 end
    local size = math.min(CHECK_BOX, width - 4)
    local inset = math.floor((width - size) / 2 + 0.5)
    local checked = cb:GetCheckedTexture()
    local disabledChecked = cb.GetDisabledCheckedTexture and cb:GetDisabledCheckedTexture()
    for _, region in ipairs({ cb:GetRegions() }) do
        if region ~= checked and region ~= disabledChecked and region:IsObjectType("Texture") then
            region:SetAlpha(0)
        end
    end
    local fill = cb:CreateTexture(nil, "BACKGROUND")
    fill:SetColorTexture(0.02, 0.02, 0.02, 1)
    fill:SetPoint("TOPLEFT", inset, -inset)
    fill:SetPoint("BOTTOMRIGHT", -inset, inset)
    local top, bottom, left, right = Edge(cb), Edge(cb), Edge(cb), Edge(cb)
    top:SetPoint("TOPLEFT", fill, "TOPLEFT");         top:SetPoint("TOPRIGHT", fill, "TOPRIGHT");       top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT"); bottom:SetHeight(1)
    left:SetPoint("TOPLEFT", fill, "TOPLEFT");        left:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT");  left:SetWidth(1)
    right:SetPoint("TOPRIGHT", fill, "TOPRIGHT");     right:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT"); right:SetWidth(1)
    local hover = cb:CreateTexture(nil, "HIGHLIGHT")
    hover:SetColorTexture(1, 1, 1, 0.08)
    hover:SetAllPoints(fill)
    if checked then
        -- The stock check overhangs its box a little, as Blizzard draws it.
        checked:ClearAllPoints()
        checked:SetPoint("TOPLEFT", fill, "TOPLEFT", -3, 3)
        checked:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 3, -3)
        checked:SetDesaturated(true)
        local r, g, b = 1, 1, 1
        if S.GetAccentColor then r, g, b = S.GetAccentColor() end
        checked:SetVertexColor(r, g, b)
        cb.ztCheck = checked
    end
end

-- S.ScrollBar only knows Blizzard's newer scroll bars (Track, Back, Forward).
-- UIPanelScrollFrameTemplate's is a Slider with two arrow buttons: this gives it
-- the same look, a slim white strip without arrows. The stock thumb stays,
-- invisible, as the part you drag; the strip follows it.
local function SkinOldScrollBar(scroll, bar, S)
    local thumb = bar:GetThumbTexture()
    if not thumb then return end
    S.FadeRegions(bar)
    thumb:SetAlpha(0)
    local name = bar:GetName()
    for _, key in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
        local arrow = bar[key] or (name and _G[name .. key])
        if arrow then S.FadeRegions(arrow) end
    end
    local strip = bar:CreateTexture(nil, "ARTWORK")
    strip:SetColorTexture(1, 1, 1, 0.3)
    strip:SetPoint("TOP", thumb, "TOP")
    strip:SetPoint("BOTTOM", thumb, "BOTTOM")
    strip:SetWidth(4)
    -- As long as the part of the contents in view; hidden when all of it is.
    local function Fit()
        local range, view, height = scroll:GetVerticalScrollRange(), scroll:GetHeight(), bar:GetHeight()
        strip:SetShown(range > 0.5)
        if range > 0.5 and view > 0 and height > 0 then
            thumb:SetHeight(math.max(24, height * view / (view + range)))
        end
    end
    scroll:HookScript("OnScrollRangeChanged", Fit)
    bar:HookScript("OnShow", Fit)
    Fit()
end

function ns.BackdropSkin(opts)
    local prefix, dbKey = opts.prefix, opts.dbKey
    -- The addon loads before us (OptionalDeps): without it there is nothing
    -- to watch and no hook is installed.
    if not (C_AddOns and C_AddOns.IsAddOnLoaded(opts.addon)) then return end

    local S                                               -- skin API, once its callback ran
    local roots = setmetatable({}, { __mode = "k" })      -- the addon's named frames
    local backdrops = setmetatable({}, { __mode = "k" })  -- frame -> { bg = { r, g, b, a }, brd = { r, g, b, a } }
    local skinned = setmetatable({}, { __mode = "k" })    -- widgets already skinned
    local checkboxes = setmetatable({}, { __mode = "k" }) -- for accent recolors
    local thumbs = setmetatable({}, { __mode = "k" })     -- slider thumbs, the same
    local pendingArt = setmetatable({}, { __mode = "k" }) -- protected frames waiting for combat to end
    -- Every frame of the addon seen so far: the named roots and everything
    -- found under them. The CreateFrame hook runs for every addon's frames,
    -- Blizzard's forbidden ones included (aura containers), which can't even
    -- be indexed from addon code. So it never touches a new frame's parent:
    -- it only looks the parent up in this table of our own.
    local known = setmetatable({}, { __mode = "k" })
    local busy = false
    local scanQueued, waitingForCombat = false, false

    local function IsOurName(name)
        return type(name) == "string" and name:sub(1, #prefix) == prefix
    end

    ---------------------------------------------------------------------------
    --  Backdrops
    ---------------------------------------------------------------------------
    local function PanelColor()
        if S and S.GetPanelColor then
            local r, g, b = S.GetPanelColor()
            if r then return r, g, b end
        end
        return PANEL_R, PANEL_G, PANEL_B
    end

    local function ApplyColors(f)
        local state = backdrops[f]
        if not state or not f:GetBackdrop() then return end
        local bg, brd = state.bg, state.brd
        local pr, pg, pb = PanelColor()
        local r, g, b, br, bgr, bb
        if S and opts.Background then r, g, b = opts.Background(S, bg[1], bg[2], bg[3], pr, pg, pb) end
        if S and opts.Border then br, bgr, bb = opts.Border(S, brd[1], brd[2], brd[3], pr, pg, pb) end
        if not r then r, g, b = pr, pg, pb end
        if not br then br, bgr, bb = BORDER_R, BORDER_G, BORDER_B end
        busy = true
        f:SetBackdropColor(r, g, b, bg[4])
        f:SetBackdropBorderColor(br, bgr, bb, brd[4])
        busy = false
    end

    -- Swaps the addon's art for the flat one. On a protected frame (a
    -- window holding secure buttons) it waits for the end of combat.
    local function ApplyArt(f)
        if InCombatLockdown() and f:IsProtected() then
            pendingArt[f] = true
            return
        end
        local art, flat = f:GetBackdrop(), FLAT
        if art and not art.bgFile then
            flat = FLAT_EDGE
        elseif art and not art.edgeFile and opts.keepBorderless then
            flat = FLAT_FILL
        end
        busy = true
        f:SetBackdrop(flat)
        busy = false
        ApplyColors(f)
    end

    local function HookBackdrop(f)
        if backdrops[f] or not f.SetBackdrop or f:IsForbidden() or ExplicitlyProtected(f) then return end
        local art = f:GetBackdrop()
        if art and IsIcon(art) then return end
        local state = { bg = { 1, 1, 1, 1 }, brd = { 1, 1, 1, 1 } }
        backdrops[f] = state
        hooksecurefunc(f, "SetBackdrop", function(self, art)
            if busy or not art then return end
            ApplyArt(self)
        end)
        hooksecurefunc(f, "SetBackdropColor", function(self, r, g, b, a)
            if busy then return end
            state.bg = { r or 1, g or 1, b or 1, a or 1 }
            ApplyColors(self)
        end)
        hooksecurefunc(f, "SetBackdropBorderColor", function(self, r, g, b, a)
            if busy then return end
            state.brd = { r or 1, g or 1, b or 1, a or 1 }
            ApplyColors(self)
        end)
        -- Already painted by the addon: start from its colors.
        if f:GetBackdrop() then
            local r, g, b, a = f:GetBackdropColor()
            state.bg = { r or 1, g or 1, b or 1, a or 1 }
            r, g, b, a = f:GetBackdropBorderColor()
            state.brd = { r or 1, g or 1, b or 1, a or 1 }
            ApplyArt(f)
        end
    end

    ---------------------------------------------------------------------------
    --  Widgets, told apart by the keys their Blizzard template gives them
    ---------------------------------------------------------------------------
    local function SkinWidget(f)
        if f:IsObjectType("CheckButton") then
            if f:GetCheckedTexture() then
                SkinCheckbox(f, S)
                checkboxes[f] = true
            else
                return
            end
        elseif f:IsObjectType("EditBox") then
            if HasSides(f) then S.EditBox(f) else return end
        elseif f:IsObjectType("ScrollFrame") then
            local name = f:GetName()
            local bar = f.ScrollBar or (name and _G[name .. "ScrollBar"])
            if not bar then return end
            if bar:IsObjectType("Slider") then SkinOldScrollBar(f, bar, S) else S.ScrollBar(bar) end
        elseif f:IsObjectType("Slider") then
            local thumb = f:GetOrientation() == "HORIZONTAL" and f:GetThumbTexture()
            if not thumb then return end
            thumb:SetColorTexture(S.GetAccentColor())
            thumb:SetSize(8, 14)
            thumbs[thumb] = true
        elseif f:IsObjectType("Button") then
            if f.SetupMenu then
                S.Dropdown(f)
            elseif HasSides(f) then
                S.Button(f)
            elseif IsCloseButton(f) then
                S.CloseButton(f)
            else
                return
            end
        elseif f.Track and (f.Back or f.Forward) then
            S.ScrollBar(f) -- a newer scroll bar placed beside its scroll frame
        else
            return
        end
        skinned[f] = true
    end

    local function Visit(f)
        if f.SetBackdrop and f:GetBackdrop() then HookBackdrop(f) end
        if not skinned[f] and not f:IsProtected() and not (opts.Skip and opts.Skip(f)) then
            SkinWidget(f)
        end
    end

    local function Walk(frame, depth)
        -- Inside a skinned widget are EllesmereUI's own frames: its button border
        -- is a backdrop frame, and taking that over would cover the label. A
        -- scroll frame still holds the addon's contents.
        if skinned[frame] and not frame:IsObjectType("ScrollFrame") then return end
        for _, child in ipairs({ frame:GetChildren() }) do
            if Accessible(child) and not child:IsForbidden() then
                known[child] = true
                Visit(child)
                -- The module's own extras; it gets protected frames too, and
                -- must only touch their textures.
                if opts.Visit then ns.SafeCall(opts.Visit, child, S) end
                if depth < MAX_DEPTH then Walk(child, depth + 1) end
            end
        end
    end

    local combatWaiter = CreateFrame("Frame")

    local function ScanAll()
        scanQueued = false
        if not S then return end
        if InCombatLockdown() then
            if not waitingForCombat then
                waitingForCombat = true
                combatWaiter:RegisterEvent("PLAYER_REGEN_ENABLED")
            end
            return
        end
        for root in pairs(roots) do
            if not root:IsForbidden() then
                if root.SetBackdrop then HookBackdrop(root) end
                if opts.Root then ns.SafeCall(opts.Root, root, S) end
                Walk(root, 1)
            end
        end
    end

    local function QueueScan()
        if scanQueued then return end
        scanQueued = true
        C_Timer.After(0, ScanAll)
    end

    combatWaiter:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        waitingForCombat = false
        for f in pairs(pendingArt) do
            pendingArt[f] = nil
            -- Cleared by the addon meanwhile (a "none" border): stays cleared.
            if f:GetBackdrop() then ApplyArt(f) end
        end
        ScanAll()
    end)

    ---------------------------------------------------------------------------
    --  Catching the addon's frames
    ---------------------------------------------------------------------------
    local function AddRoot(f)
        if roots[f] or not Accessible(f) or f:IsForbidden() then return end
        roots[f] = true
        known[f] = true
        -- Widgets built before the window first shows are skinned before it draws.
        f:HookScript("OnShow", function()
            if S and not InCombatLockdown() then Walk(f, 1) end
        end)
        if S and f.SetBackdrop then HookBackdrop(f) end
    end

    hooksecurefunc("CreateFrame", function(frameType, name, parent, template)
        if not ns.db[dbKey] then return end
        if frameType == "GameTooltip" then return end
        if type(template) == "string" and template:find("Secure", 1, true) then return end
        local named = IsOurName(name)
        -- A frame made inside one we have seen (menus and buttons the addon
        -- adds later); `known[parent]` never indexes `parent` itself.
        if not named and not (parent ~= nil and known[parent]) then return end
        if named then
            local f = _G[name]
            if type(f) == "table" and f.GetObjectType then AddRoot(f) end
        end
        QueueScan()
    end)

    ns.OnEllesmereSkin(function(skin)
        if not ns.db[dbKey] then return end
        S = skin
        for _, name in ipairs(opts.frames or {}) do
            if _G[name] then AddRoot(_G[name]) end
        end
        for root in pairs(roots) do
            if root.SetBackdrop then HookBackdrop(root) end
        end
        ScanAll()
        if S.OnLooksChanged then
            S.OnLooksChanged(function()
                for f in pairs(backdrops) do ApplyColors(f) end
                local r, g, b = S.GetAccentColor()
                for f in pairs(checkboxes) do
                    if f.ztCheck then f.ztCheck:SetVertexColor(r, g, b) end
                end
                for thumb in pairs(thumbs) do thumb:SetColorTexture(r, g, b) end
            end)
        end
    end)
end
