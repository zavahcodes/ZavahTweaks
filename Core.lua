-------------------------------------------------------------------------------
--  ZavahTweaks: core. Saved settings, a tiny module registry, a shared
--  secret-value helper and the EllesmereUI skin registration.
--
--  Adding a feature = one file in Modules/ that calls ns.RegisterModule{...}
--  and one line in the .toc. The core merges its defaults into the saved
--  variables, builds its options section and calls its OnLoad once settings
--  are ready. Modules read ns.db at call time, so options apply live.
--
--  Module spec:
--    key      unique id (string)
--    name     section header in the options panel (consecutive modules with
--             the same name share one header)
--    defaults { settingKey = defaultValue, ... }
--    options  list of controls, each one of:
--               { type = "checkbox", key, label, tooltip }
--               { type = "slider",   key, label, tooltip, min, max, step, format }
--                 (format: optional fn(value) -> label text)
--               { type = "dropdown", key, label, tooltip, choices = { {value, text}, ... } }
--    OnLoad   optional fn(db), called once after saved variables load
--    Refresh  optional fn(db), called whenever one of its settings changes
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

ns.modules = {}
ns.DEFAULTS = {}

-- Live table; replaced by the saved one on ADDON_LOADED.
ns.db = {}

function ns.RegisterModule(module)
    assert(type(module) == "table" and module.key, "ZavahTweaks: module needs a key")
    for k, v in pairs(module.defaults or {}) do
        assert(ns.DEFAULTS[k] == nil, "ZavahTweaks: duplicate setting " .. k)
        ns.DEFAULTS[k] = v
        ns.db[k] = v
    end
    ns.modules[#ns.modules + 1] = module
    return module
end

local function SafeCall(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then geterrorhandler()(err) end
end
ns.SafeCall = SafeCall

-------------------------------------------------------------------------------
--  Shared helpers
-------------------------------------------------------------------------------
local issecretvalue = issecretvalue
function ns.IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

-------------------------------------------------------------------------------
--  EllesmereUI skins. EllesmereUI.RegisterSkin keeps only the first
--  registration per name, so ZavahTweaks registers once and every skin
--  module adds its callback here: fn(S), S being EllesmereUI's skin API
--  (EllesmereUI/SKINNING_API.md). It runs once at PLAYER_LOGIN, after our
--  ADDON_LOADED (so ns.db is the saved one), and only while EllesmereUI's
--  Blizzard Skins+ > Third-Party Addons > ZavahTweaks is on.
-------------------------------------------------------------------------------
local skinCallbacks = {}
function ns.OnEllesmereSkin(fn)
    skinCallbacks[#skinCallbacks + 1] = fn
end

if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(ADDON_NAME, function(S)
        for i = 1, #skinCallbacks do
            SafeCall(skinCallbacks[i], S)
        end
    end)
end

-------------------------------------------------------------------------------
--  Loader
-------------------------------------------------------------------------------
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    ZavahTweaksDB = ZavahTweaksDB or {}
    for k, v in pairs(ns.DEFAULTS) do
        if ZavahTweaksDB[k] == nil then ZavahTweaksDB[k] = v end
    end
    ns.db = ZavahTweaksDB
    for _, module in ipairs(ns.modules) do
        if module.OnLoad then SafeCall(module.OnLoad, ns.db) end
    end
    if ns.InitOptions then ns.InitOptions() end
end)
