-------------------------------------------------------------------------------
--  Profession cooldowns in chat: on login and /reload, prints the remaining
--  time of every cooldown that Profession Cooldown Tracker Forever (by Jensok)
--  tracks, for all characters, ready ones included.
--
--  Only reads its saved variable ProfessionCooldownTrackerForeverDB:
--    .realms[realm][charKey] = { name, class, cds = { [key] = { expires, name } } }
--    .tracked  = { { key, enabled }, ... }   (disabled keys are skipped)
--    .settings.hidden["realm|charKey|key"]   (entries hidden in its window)
--  It rescans the current character 3 s after PLAYER_LOGIN, so we print a
--  bit later to show fresh data. Its files are not modified.
-------------------------------------------------------------------------------
local _, ns = ...

local PCTF = "ProfessionCooldownTrackerForever"
local PRINT_DELAY = 6

local floor, format = math.floor, string.format

local module = ns.RegisterModule({
    key = "profCooldownChat",
    name = "Profession Cooldown Tracker",
    defaults = {
        profCDChatOnLogin = true,
    },
    options = {
        { type = "checkbox", key = "profCDChatOnLogin", label = "Print profession cooldowns on login",
          tooltip = "On login and /reload, writes the remaining time of every cooldown tracked by "
              .. "Profession Cooldown Tracker Forever to the chat, for all your characters. "
              .. "Only does something when that addon is loaded." },
    },
})

local function IsLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
    return IsAddOnLoaded and IsAddOnLoaded(name)
end

-- Same format as PCTF's window
local function FormatTime(sec)
    if sec <= 0 then return "|cff40ff40Ready|r" end
    local d = floor(sec / 86400)
    local h = floor(sec % 86400 / 3600)
    local m = floor(sec % 3600 / 60)
    local s = floor(sec % 60)
    if d > 0 then return format("%dd %02dh %02dm", d, h, m) end
    if h > 0 then return format("%dh %02dm", h, m) end
    return format("%dm %02ds", m, s)
end

local function ColoredName(name, class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and c.colorStr then return "|c" .. c.colorStr .. name .. "|r" end
    return name
end

local function PrintCooldowns()
    local DB = ProfessionCooldownTrackerForeverDB
    if type(DB) ~= "table" or type(DB.realms) ~= "table" then return end

    local active = {}
    for _, e in ipairs(DB.tracked or {}) do
        if e.enabled ~= false then active[e.key] = true end
    end
    local hidden = DB.settings and DB.settings.hidden or {}

    local now = GetServerTime()
    local list, realmCount = {}, 0
    for rName, chars in pairs(DB.realms) do
        if rName ~= "" then realmCount = realmCount + 1 end
        for cKey, data in pairs(chars) do
            for key, rec in pairs(data.cds or {}) do
                if active[key] and not hidden[rName .. "|" .. cKey .. "|" .. key] then
                    list[#list + 1] = {
                        realm = rName,
                        char = data.name or cKey,
                        class = data.class,
                        name = rec.name or key,
                        remaining = (rec.expires or 0) - now,
                    }
                end
            end
        end
    end
    if #list == 0 then return end

    table.sort(list, function(a, b)
        if a.remaining ~= b.remaining then return a.remaining < b.remaining end
        if a.char ~= b.char then return a.char < b.char end
        return a.name < b.name
    end)

    local showRealm = realmCount > 1
    print("|cff66ccffZavahTweaks|r Profession cooldowns:")
    for _, e in ipairs(list) do
        local who = ColoredName(e.char, e.class)
        if showRealm and e.realm ~= "" then who = who .. " |cff888888(" .. e.realm .. ")|r" end
        print(format("  %s: %s - %s", who, e.name, FormatTime(e.remaining)))
    end
end

module.OnLoad = function()
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN") -- fires on login and on /reload, not on zoning
    f:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        if not ns.db.profCDChatOnLogin or not IsLoaded(PCTF) then return end
        C_Timer.After(PRINT_DELAY, function() ns.SafeCall(PrintCooldowns) end)
    end)
end
