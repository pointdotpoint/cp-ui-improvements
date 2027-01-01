# cp-ui-improvements

Cyberpunk 2077 UI tweaks. The first mod here is **Character Creator UI Improvements**. It adds a paged, clickable grid with favorites to the character creator's option rows, so you don't have to step through hundreds of entries one at a time with ◁ ▷.

## Character Creator UI Improvements

### Rows with a grid
Every row you step through with ◁ ▷ and that has two or more entries (since 1.2.0; up to 1.1.2 it was nine rows: hairstyle, mouth, nose, jaw, ears, cyberware, facial tattoos, piercings and eye makeup). The rule is `CCUI_GetsGrid` in `GridTargets.reds`: the game builds a `ColorPicker` row for the color rows, which have its own swatch grid, and a `Selector` row for everything else, and every `Selector` row gets a grid. That includes rows added by other mods.

| Kind of row | Examples | Entries come from |
|---|---|---|
| Switcher | skin type, hairstyle, eyebrows, beard, tattoos, piercings, makeup | `gameuiSwitcherInfo.options` |
| Morph | eyes, nose, mouth, jaw, ears, nails | `gameuiMorphInfo.morphNames` |
| Appearance without thumbnails | facial scars, teeth | `gameuiAppearanceInfo.definitions` |

A row is told apart by its `uiSlot`, as the game does it, or by its internal name if it has none (`CCUI_RowKey`). If two rows in the list would share a key, the second one is left as the game made it. Not covered: the color rows and voice tone.

### What it does
- Each of those rows gets the same `◁ ▦ ▷` layout as Skin Tone and Hair Color, using the vanilla gallery art. The middle ▦ opens the grid for that row. Rows with only one entry are left alone. The game swaps a row's entries when another row changes (lip makeup has one entry until a lip makeup style is picked), so the rule runs again each time a row gets a new option, and the ▦ comes and goes with it.
- It works in the New Game creator and in edit mode (mirrors and ripperdocs).
- **The grid** opens on the right, over the option list, so the model stays visible. It shows 27 entries per page (3×9), titled with the row's name (e.g. "NOSE").
  - Each tile shows the display name, the index and the internal name, so modded entries that share a display name can be told apart.
  - It opens on the page with the current entry, which is highlighted in cyan.
  - Clicking a tile applies it right away, and the grid stays open so you can try several in a row.
- **Search bar above the list:** type a word and only the rows with it stay ("hair": hairstyle, hair color, modded hair rows).
  - Every typed word has to occur in the row's name or its internal names (`uiSlot`, option name). Those are English in every game language. Case and accents don't matter.
  - X or an empty text brings every row back. Esc, Enter or a click elsewhere leaves the bar and keeps the filter.
  - Rows are hidden with `SetVisible`, never removed or moved: the game finds them by their position in the list.
- **Favorites:** the star button in the footer, before CLOSE, favorites or unfavorites the entry currently applied. It's gold when that entry is a favorite.
  - Favorites are listed first, with a gold star in the tile's corner, and counted per category in the header. Tiles that aren't favorites show no star. Clicking a tile's gold star unfavorites it without applying it.
  - They're keyed as `<row key>:<internal name>` (the row key is the `uiSlot`), so they survive mods being added or removed, and they're shared across all saves (Codeware persistent storage).
  - A short notice ("Added to favorites: …" / "Removed from favorites: …") appears above the buttons and fades out.
- **Minimize rows:** every row (including voice tone) gets a small `[–]` left of its name. Minimizing collapses the row to a single bare line with its name and value (no frame); `[+]` expands it again. The collapsed row's arrows and buttons are disabled, so it can't be changed by accident. Minimized rows are remembered across sessions and saves, keyed by the option's internal name (`voice_tone` for the voice switcher). Color-swatch rows show only their name while minimized.
- **Paging:** `<` and `>` around the page numbers (wrapping around), or the mouse wheel over the grid. The current page's number is cyan; with many pages the footer shows the first, the last and the ones around the current page, with "..." between (at most 7 slots). **CLOSE**, or Esc, closes the grid.
- **Search box** (top right of the grid, always visible): click it and type; the grid filters as you type, case-insensitive, by display name or internal name (e.g. `bob` or `hx_`), favorites still first. While the box has focus, the menu's own key actions are held off (so Esc doesn't close the grid); Enter, Esc or a click anywhere else leaves the box and keeps the filter. If something else takes the focus away while you're typing (another mod clearing the menu's focus), the box takes it back on the next frame. X clears it, and opening another row's grid starts unfiltered. The header reads "N of M options" while filtering.
- **Controller** (`PadNav.reds`): **A** on a grid row (not on its ◁ ▷) opens its grid with a focus on the current entry. In the grid, **D-pad** moves the focus (left / right in reading order, past the first or last tile or row to the previous or next page), **A** applies, **LB / RB** page, **Y** favorites or unfavorites, **B** closes. The first D-pad press in a grid opened with the mouse just shows the focus. While it's shown, moving the cursor over a tile moves the focus there, and a mouse click ends it. The buttons are read raw from Codeware's `Input/Key`, so only presses from a controller count; search needs a keyboard.
- **Follows your HUD colors.** With [HUD Painter](https://www.nexusmods.com/cyberpunk2077/mods/14935) installed, the grid, buttons, row toggles and highlights take their colors (`MainColors.Red`, `.Blue`, `.Gold`, …) from its active preset, read each time the appearance menu builds its list (`HudColors.reds`). Without it they're the game's own. The colors can't be read from `main_colors.inkstyle` directly: once loaded, its style list is empty.
- While a grid is open, confirm and randomize inputs are blocked so a stray click can't finish character creation.
- A pick goes through the row itself, exactly like a ◁ ▷ step: the row's label changes at once and the arrows step on from the pick (since 1.1.1, Nexus #1148379).
- While a grid is open, the camera is asked back to that row's view after every change the menu makes (V's head for hairstyles). Since 1.1.2 the rows under the grid don't move the camera, and the view is asked for again when something other than the menu moved it (not seen happening in a test yet).
- The vanilla ◁ ▷ arrows keep working.
- Not supported yet: thumbnails, hotkeys.

### Requirements
redscript and Codeware. Optional: HUD Painter, whose colors the mod's UI follows. Tested setup for 1.2.0 (1.3.0: see `docs/release-testing.md`): patch 2.51 (redscript 0.5.32, Codeware 1.22.3), 2.5 (redscript 0.5.32, Codeware 1.21.4) and 2.31 (redscript 0.5.31, Codeware 1.20.5).

### Install / uninstall
```sh
scripts/deploy.sh              # copies src/r6/scripts/CPUIImprovements -> <game>/r6/scripts/
scripts/deploy.sh --uninstall
```
Set `CP2077_DIR` if the game isn't at `~/.local/share/Steam/steamapps/common/Cyberpunk 2077`.

### Release
```sh
scripts/release-check.sh   # every offline check below, then builds the package; exits non-zero on any FAIL
scripts/package.sh         # just build + verify dist/CharacterCreatorUIImprovements-<version>.zip
```
`release-check.sh` runs, in order:
0. **Tooling sanity:** an empty script must compile (if not, the compiler doesn't match the game, see `RS_VER` below) and a deliberately broken one must be reported as failing. redscript-cli 0.5.x exits 0 even on failed builds, so `scripts/lib.sh` judges success by the compiler's output.
1. **Lint** with the redscript matching the game (`RS_VER`).
2. **Compile** against the vanilla bundle plus Codeware.
3. **Compile** with every mod installed in the game folder. Only diagnostics in our files count.
4. **Compile** with the redscript 1.0 preview. Our files must be clean; Codeware 1.19 itself has errors under 1.0.
5. **Nexus compatibility:** mods in [rfuzzo/cyberpunk-nexus-script-dump](https://github.com/rfuzzo/cyberpunk-nexus-script-dump) that annotate the same classes. Duplicate `@addMethod`/`@addField` names on the classes we touch fail the check. A `@replaceMethod` on a method we wrap is reported as a note, since our wrapper runs around the replacement. Each of those mods is then compiled next to ours. Mods that don't compile on the current game version even without ours are reported separately.
6. **Tests:** every `tests/*.py` must end with `RESULT: PASS` (see Tests below).
7. **Package:** builds the zip, checks it contains exactly `r6/scripts/CPUIImprovements/CharacterCreator/*.reds`, and compiles the extracted copy. It refuses to package if debug logging is on.

Release docs: `CHANGELOG.md`, `docs/nexus-description.bbcode` (paste into the Nexus description, which uses BBCode) and `docs/release-testing.md` (in-game test sheet). Bump the version in `ModInfo.reds` (`CCUI_Version()`).

### Compile check (offline, no game launch)
```sh
scripts/check.sh          # our scripts + Codeware against the vanilla bundle
scripts/check.sh --full   # plus every installed mod (reports only our diagnostics)
scripts/check.sh --log    # errors / mod lines from the game's last compile log
```
The first run builds `redscript-cli` into `.tools/`. Its version must match the game's `scc.exe`, or it can't read the game's script bundle ("failed to fill whole buffer"): `RS_VER` picks it, 0.5.32 (patch 2.5) by default. For patch 2.31, point `CP2077_DIR` at a 2.31 install, or at a folder holding its `r6/cache/final.redscripts` and `red4ext/plugins/Codeware/Scripts`:

```bash
RS_VER=0.5.31 CP2077_DIR=/path/to/game-2.31 scripts/check.sh
```

### Code (`src/r6/scripts/CPUIImprovements/CharacterCreator/`)
- `GridTargets.reds`: which rows get a grid, plus adapters that read switcher, morph and appearance entries (count, label, internal name, favorite key, title).
- `MenuHooks.reds`: hooks on `characterCreationBodyMorphMenu`:
  - `InitializeList`, `CreateEntry`, `OnButtonRelease`, `ConfirmCustomizedCharacter`
  - `OnSliderChange`, `OnColorChange`, `RefreshList`, `OnHoverOverOption`: with a grid open, the camera stays on its row (also a hook on `OnSetCameraSetupEvent` of `inkCharacterCreationPuppetPreviewGameController`)
  - `CCUI_OpenFor(option)` and `CCUI_Apply(index)`. The latter mirrors vanilla `OnSliderChange` → `ApplyChangeToOption`.
- `SelectorGallery.reds`: restyles a `Selector` row (`characterCreationBodyMorphOption`) with the gallery art and adds the middle button, which opens that row's own option. Wraps of `SetOption` and `ResetOption` give or take the button when a row gains or loses its entries later (lip makeup after a lip makeup style). It also reports the hovered row to the menu for the controller's A.
- `OptionGridOverlay.reds`: the Codeware `inkCustomController` overlay, one instance reused for every row: paging (`CCUI_PageSlots`), search (Codeware `HubTextInput`) and the controller's focus.
- `OptionSearch.reds`: the search bar above the list: `CCUISearchBar` (Codeware `TextInput` with the look of the rows' cells), `CCUIOptionSearch` (reads the rows' names when the player enters the bar, filters on each change of the text) and its menu hooks.
- `KeyGuard.reds`: F and Enter typed in a search box don't press the button under the pointer.
- `SearchFocus.reds`: `CCUISearchFocus`, the keyboard focus of that bar and of the grid's search box: keeps the menu's keys off while the player types, takes a stolen focus back, leaves on Esc, Enter or a click elsewhere.
- `PadNav.reds`: controller support. `CCUIPadInput` (a `ScriptableService`) registers Codeware's `Input/Key` callback the first time a menu builds its list and passes controller buttons (and mouse presses, which end the pad's focus) to the open menu.
- `HudColors.reds`: reads HUD Painter's active preset (only when HUD Painter is installed, via `@if(ModuleExists("HudPainter"))`).
- `Style.reds`: drawing helpers and the palette (`CCUI_Red()`, …), which reads HUD colors with the game's values as fallbacks. Use the palette functions, never literal `HDRColor`s.
- `OptionFavorites.reds`: the favorites store, a `ScriptableService` with a `persistent` `array<CName>`.
- `RowCollapse.reds`: the minimize toggle. It wraps `CreateVoiceOverSwitcher` for the voice row; other rows attach from the `CreateEntry` wrap. `RowLayoutStore` is a persistent service holding the minimized rows.
- `ModInfo.reds`: version constant and log switches.

Logging uses Codeware `ModLog(n"CCUIImprovements", ...)`, which writes to `<game>/bin/x64/plugins/cyber_engine_tweaks/gamelog.log` (flushed with a delay while the game runs). Release builds log one line at startup (`Character Creator UI Improvements <version> ready`). Set `CCUI_DebugLogging()` to `true` in `ModInfo.reds` for verbose open, apply and confirm lines.

The in-game test sheet is `docs/release-testing.md`.

### Tests
The tests are Python ports of the `.reds` logic, run offline; each also checks that deliberate mutations of the port are caught. When changing the logic, update its port:
```sh
python3 tests/pager_test.py        # CCUI_PageSlots: which page numbers the footer shows
python3 tests/search_order_test.py # favorites-first order, search filter, the page the grid opens on
python3 tests/pad_grid_test.py     # controller focus: moves, page turns, wrap
python3 tests/hud_colors_test.py   # HUD Painter preset lookup, fallbacks
python3 tests/current_index_test.py # a grid pick goes through its row: row, game and highlight agree
python3 tests/search_focus_test.py  # the search box takes its focus back unless the player left it
python3 tests/option_search_test.py # the bar above the list: matching, accents, row positions, rebuilt lists, work per key
python3 tests/f56_launch_test.py    # rehearses tests/ingame/F56 (test only, never packaged)
python3 tests/search_keys_test.py   # no typed key reaches the menu or a row; Esc, Enter, clicks, Q / E
python3 tests/grid_rows_test.py     # which rows get a grid, row keys, favorite keys kept from 1.1.x
python3 tests/late_grid_test.py     # rows that gain or lose their entries later, minimized rows
python3 tests/text_box_test.py      # every fixed-size text of the grid fits its box
python3 tests/hit_areas_test.py     # no other click area covers the grid button, also in Appearance Change Unlocker's row
python3 tests/camera_hold_test.py   # the camera stays on the open grid's view; vanilla's with no grid open
```

## License
MIT, see `LICENSE`.
