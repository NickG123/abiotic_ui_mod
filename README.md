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

1. **Install UE4SS.** Download `UE4SS_v4.0.0.zip` (not the `zDEV` one, which opens debugging windows) from the
   [v4.0.0 release](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) and extract it into
   `AbioticFactor/Binaries/Win64/`. `dwmapi.dll` and the `ue4ss` folder should now be next to
   `AbioticFactor-Win64-Shipping.exe`.
2. **Add the mod.** Download this repository (Code > Download ZIP) and copy from it:
   - the `mod/CraftableFilter` folder into `ue4ss/Mods/`
   - everything inside `ue4ss-config` into `ue4ss/`, replacing the files that are already there

   If you already use other UE4SS mods, keep your own `ue4ss/Mods/mods.txt`, because replacing it can switch them off.
3. **Linux only:** in Steam, set the game's launch options to:

   ```
   WINEDLLOVERRIDES="dwmapi=n,b" %command%
   ```

The two `.ini` files are UE4SS's own settings for Abiotic Factor, minus five sections that crash the game with UE4SS
v4.0.0. Use these rather than the ones UE4SS provides.

The `mods.txt` file switches off the mods that come with UE4SS, such as the ones that enable the game's console and cheat
manager. Only UE4SS's own keyboard shortcuts (`Keybinds`) stay on. This mod doesn't need the others. To switch one back
on, change its `0` to `1` in `ue4ss/Mods/mods.txt`.

Start the game. The mod is running if `ue4ss/UE4SS.log` contains `[CraftableFilter] ready`.

To uninstall the mod, delete `ue4ss/Mods/CraftableFilter`. To remove UE4SS too, delete `dwmapi.dll` and the `ue4ss`
folder, and clear the launch options.

## Tested with

Abiotic Factor 1.6.0.33428 and UE4SS v4.0.0, on Linux with Proton Experimental, in a world hosted by the player. Windows
and joining someone else's world haven't been tested yet. A game update can break the mod until it is adjusted.

## License

[MIT](LICENSE). The files in `ue4ss-config` come from UE4SS and are under [its own MIT license](ue4ss-config/LICENSE).
