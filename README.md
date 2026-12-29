# CraftableFilter

A mod for [Abiotic Factor](https://store.steampowered.com/app/427410/) that makes it easier to see what you can cook,
brew and mix with what you're carrying.

## Features

- **Sorted recipe pages.** The journal's soups, brews and concoctions are sorted into groups, each with a count:
  1. New, and you can make it now
  2. Known, and you can make it now
  3. New, but you're missing ingredients
  4. Other known recipes
  5. Recipes with ingredients you haven't discovered
- **Right-click lookup.** Right-click an item in your inventory to open the soups, brews or concoctions that use it, or
  its distillation. The matches are listed first.
- **Item descriptions.** Hovering over an item also shows how many brews use it and what it distills to.
- **No spoilers.** Undiscovered ingredients are never named. An item's recipes only show up once you've found the item,
  and its distillation only once you've distilled it.

"You can make it" looks at your backpack and hotbar, and ignores the cooking pot.

The mod only changes your own screen, not the world or your save.

## Install

The mod needs [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS), which loads Lua mods into the game. Close the game first.
All paths below are inside the game's folder (in Steam: right-click the game > Manage > Browse local files).

1. **Install UE4SS.** Download `zDEV-UE4SS_v4.0.0.zip` from the
   [v4.0.0 release](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) and extract it into
   `AbioticFactor/Binaries/Win64/`. `dwmapi.dll` and the `ue4ss` folder should now be next to
   `AbioticFactor-Win64-Shipping.exe`.
2. **Add UE4SS's settings for this game.** Copy the two `.ini` files from `ue4ss/CustomGameConfigs/Abiotic Factor/` into
   `ue4ss/`.
3. **Fix a crash in those settings.** In the copied `ue4ss/VTableLayout.ini`, delete these five sections, each from its
   `[Name]` line up to the next one: `[FField]`, `[FProperty]`, `[FNumericProperty]`, `[FObjectPropertyBase]` and
   `[FMulticastDelegateProperty]`. With UE4SS v4.0.0, the game crashes if they are left in.
4. **Add the mod.** Copy `mod/CraftableFilter` from this repository into `ue4ss/Mods/`.
5. **Linux only:** in Steam, set the game's launch options to:

   ```
   WINEDLLOVERRIDES="dwmapi=n,b" %command%
   ```

Start the game. The mod is running if `ue4ss/UE4SS.log` contains `[CraftableFilter] ready`.

To uninstall the mod, delete `ue4ss/Mods/CraftableFilter`. To remove UE4SS too, delete `dwmapi.dll` and the `ue4ss`
folder, and clear the launch options.

## Tested with

Abiotic Factor 1.6.0.33428 and UE4SS v4.0.0, on Linux with Proton Experimental, in a world hosted by the player. Windows
and joining someone else's world haven't been tested yet. A game update can break the mod until it is adjusted.
