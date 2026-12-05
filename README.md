# ZavahTweaks

A small standalone addon with UI tweaks that Blizzard's UI doesn't offer on its own.

## Features

- **World map zoomed on player**: the world map always opens on your zone, centered on your character, and follows you while it's open (drag the map to stop, double-click it to follow again). Each map remembers the zoom you leave it at with the mouse wheel; maps you haven't zoomed yet use the last zoom you set. Entering a new zone with the map open switches to its map. Based on [Persistent World Map](https://www.curseforge.com/wow/addons/persistent-world-map) by LudiusMaximus (MIT License).
- **Windowed map size**: a slider (% of Blizzard's size) that resizes the windowed map frame itself (not its scale), keeping the map's shape, so text and icons stay the same size. Made for Leatrix Maps' simple map frame.
- **Quest icons on continent maps**: the continent and Azeroth maps show an icon for every quest in your log from every zone (Blizzard only shows the tracked one there), with a slider for the icon size. Hover for the objectives; click to track the quest and open its zone. Idea from OpenMap's "Quests from every zone".
- **EllesmereUI Theme**: one options section with a checkbox per skin:
  - **Flight map**: gives the flight master's map the EllesmereUI window style (EllesmereUI skins the gossip window but not the flight map). Uses EllesmereUI's third-party skin API; turning it off needs a /reload.
  - **NeedRoll**: gives NeedRoll's window the EllesmereUI style (backdrop, border, close button, tabs, search box, panes, buttons). Works on NeedRoll's **Native** style; its Modern, Dark and ElvUI styles are left alone, as are the parts NeedRoll draws itself (rows, cards, scroll lines, text colors). NeedRoll's code is not modified; turning it off needs a /reload.
  - **TrueSpy**: gives TrueSpy's windows the EllesmereUI style: flat panel color with a thin grey border in place of TrueSpy's theme and accent border, plus EllesmereUI buttons, close buttons, checkboxes, input boxes and scroll bars. TrueSpy's window opacity and names-only mode keep working; its secure click-to-target rows are never touched. TrueSpy's code is not modified; turning it off needs a /reload.
  - **Forever Trinket Menu**: the same for Forever Trinket Menu: its bars, item list, pinned bars, options and side windows get the flat EllesmereUI panel and border, plus EllesmereUI buttons, close buttons, checkboxes and input boxes. Its border options (normal, thin, none) keep working. Item icons are cropped with a 1px black border, whichever of its skins is picked. Its secure combat lists keep their look. Turning it off needs a /reload.
  - **LayerSwap**: gives LayerSwap's panel, mini bar, menus and options page the flat EllesmereUI panel and border, plus EllesmereUI buttons, close button, checkboxes and sliders. Its background sliders and Panel edges option keep working. LayerSwap's code is not modified; turning it off needs a /reload.
  - **Forever Dungeon Journal**: gives the journal's windows the flat EllesmereUI panel and border in place of the parchment and the per-dungeon colors, plus EllesmereUI buttons, close buttons, checkboxes and scroll bars. Colors with a meaning (done, item quality) are kept. The journal's dark mode is always on with it. Its files are not modified; turning it off needs a /reload.
  - **Spy**: gives Spy's list, alert, statistics and options windows the EllesmereUI style, with EllesmereUI buttons, close buttons, checkboxes, dropdowns and scroll bars. The alert keeps the border color of its warning, and the list's bars keep the texture and colors set in Spy. Its files are not modified; turning it off needs a /reload.
  - **Auctionator**: gives Auctionator's auction house tabs (Shopping, Selling, Cancelling, Auctionator) the same EllesmereUI style as the rest of the auction house: house tabs in one row with Buy / Sell / Auctions (with the accent underline on the open one), its panels stripped into the window, flat dialogs, and EllesmereUI buttons, input boxes, checkboxes, dropdowns, scroll bars, list headers and item slots. Result rows keep Auctionator's look, as the auction house's own rows do. Its files are not modified; turning it off needs a /reload.
  - **Profession Cooldown Tracker Forever**: gives its cooldown and options windows the flat EllesmereUI panel and border, white titles and headings, squared icons, and EllesmereUI buttons, close button, checkboxes, input boxes, sliders and scroll bar; the sort radio buttons stay round with the dot in the accent color. Its Background opacity and Show window border options keep working. Its files are not modified; turning it off needs a /reload.
- **Hide Zygor world map button**: hides the button (and its POI menu) that Zygor Guides adds to the world map border.
- **Profession cooldowns in chat**: on login and `/reload`, writes the remaining time of every cooldown tracked by Profession Cooldown Tracker Forever to the chat, for all your characters (ready ones in green). Disabled cooldowns and entries hidden in its window are skipped. Only does something when that addon is loaded; its files are not modified.

Every feature can be toggled on or off on its own.

## Requirements

None. The **EllesmereUI Theme** skins only do something when EllesmereUI is installed.

## Installation

1. Download this repository (green **Code** button → **Download ZIP**) or clone it.
2. Put the folder in `World of Warcraft/<game version>/Interface/AddOns/` and make sure it's named exactly `ZavahTweaks`.
3. Restart the game or `/reload`.

## Settings

Open the settings with `/zt` (or `/zavahtweaks`), or go to **Options → AddOns → ZavahTweaks**.

Settings are saved in `ZavahTweaksDB`.

## Adding a module

1. Create a file in `Modules/` that calls `ns.RegisterModule{ key, name, defaults, options, OnLoad, Refresh }` (see the spec at the top of `Core.lua`).
2. Add it to `ZavahTweaks.toc` under `# Modules`.

The options panel builds itself from the registered modules.
