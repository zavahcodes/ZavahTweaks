-------------------------------------------------------------------------------
--  EllesmereUI TrueSpy: gives TrueSpy's windows the EllesmereUI look.
--  TrueSpy paints every window as a BackdropTemplate frame and repaints it
--  for its window opacity, accent cycling, Classic theme and names-only mode
--  (alpha 0). BackdropSkin.lua takes over those backdrop calls (flat art,
--  EllesmereUI panel color and border grey, TrueSpy's own alphas kept) and
--  skins the Blizzard widgets inside. Its secure click-to-target rows are
--  never touched.
--
--  Nothing in TrueSpy is modified. Turning the option off needs a /reload.
-------------------------------------------------------------------------------
local _, ns = ...

ns.RegisterModule({
    key = "trueSpySkin",
    name = "EllesmereUI Theme",
    defaults = {
        trueSpySkin = true,
    },
    options = {
        { type = "checkbox", key = "trueSpySkin", label = "TrueSpy",
          tooltip = "Gives TrueSpy's windows the EllesmereUI style: flat panel color with a thin border "
              .. "(in place of TrueSpy's True/Classic theme and accent border), and EllesmereUI buttons, "
              .. "close buttons, checkboxes, input boxes and scroll bars. TrueSpy's opacity and names-only "
              .. "mode keep working. Needs EllesmereUI Blizzard Skin. Turning it off takes effect after /reload." },
    },
})

ns.BackdropSkin({ addon = "TrueSpy", prefix = "TrueSpy", dbKey = "trueSpySkin" })
