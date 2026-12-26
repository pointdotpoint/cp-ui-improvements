# F40: Selection grid for the remaining creator rows

Status: approved by the user 2026-12-25 (D379), amended after the first review (see the end). Date: 2026-12-25. Target version: 1.2.0.

## Intent

The user: "let's implement the missing grids right now". Players (Nexus #1187864 and four commenters) expect the
`◁ ▦ ▷` grid on every row they can step through, not on nine of them. Eyes, eyebrows, skin type and rows added by
other mods were named.

## What exists (1.1.1 and the 1.1.2 branch)

- `CCUI_IsGridSlot` in `GridTargets.reds` is a fixed list of 9 `uiSlot` names. `CreateEntry` in `MenuHooks.reds`
  gives a row a grid when its slot is on the list and it has more than one entry.
- Entries are read through two adapters: `gameuiSwitcherInfo.options` and `gameuiMorphInfo.morphNames`.
- A pick goes through the row (`CCUI_Select` in `SelectorGallery.reds`), which handles the same two types.
- Rows are told apart by `uiSlot` in four places (tracking in `OnOptionUpdated`, `CCUI_OpenFor`, `IsOpenFor`,
  favorites key and count).

## Constraints found

- Vanilla `characterCreationBodyMorphMenu.CreateEntry` builds only two kinds of row: `ColorPicker` for a
  `gameuiAppearanceInfo` with `useThumbnails` (the colour rows, which already have the game's swatch grid), and
  `Selector` for everything else. So "every row that lacks a grid" is exactly "every `Selector` row".
- A `Selector` row holds one of three info types. The third, `gameuiAppearanceInfo` without thumbnails (skin type,
  scars, teeth, body scars, nipples, genitals), has `definitions[i].name` / `.localizedName`, and the vanilla row
  already has `m_appearanceInfo` and `SetSelectedAppearanceDefinition(info, index)`, the twin of the two setters
  the mod calls today. Source: `kb/src/vanilla-scripts/.../characterCreationBodyMorphListItem.swift` and
  `orphans.swift`.
- Slot names are data, not script. The wiki's names differ from the game's (`cyberware` vs `cyberware_switcher`),
  and rows added by other mods have names nobody can list in advance.
- kokoronasi's posted edit (adding `eyes`, `makeupLips`, `body_tattoo_switcher` to the list): read against the
  code, it does what it says for any morph or switcher row whose slot name is right, since the list is the only
  gate. The three names themselves can't be confirmed offline. The design below doesn't need them.
- Favorites are stored as `<uiSlot>:<internal name>`. Existing players' favorites must keep working.
- 1.1.2 changes `MenuHooks.reds` and `OptionGridOverlay.reds` and is uncommitted on `camera-v2-1.1.2`.

## Goals

1. Every `Selector` row with two or more entries gets `◁ ▦ ▷` and the grid, with everything the grid already does
   (favorites, search, paging, controller, HUD colours, camera hold).
2. That includes rows added by other mods, with no per-mod list.
3. The nine rows that have a grid today behave exactly as before, and saved favorites stay.

## Non-goals

- Colour rows (they have the vanilla swatch grid) and the voice tone row (not a `Selector` row).
- Thumbnails in tiles. A setting to choose which rows get a grid.
- Fixing the two search box items parked for a later version (notes, 12-20).

## Anti-goals

- No row loses a favorite, and no favorite key changes for the nine current rows.
- No list of slot names to maintain. No `@replaceMethod`.
- A row the mod can't identify safely stays vanilla rather than getting a grid that might act on another row.

## Approaches

| | Approach | For | Against |
|---|---|---|---|
| A | Add the 11 morph/switcher slot names to the list; appearance rows next release | Smallest diff | Needs a game run just to learn the names; modded sections never covered; a second release for 6 rows; the list goes stale again |
| B | **Rule by row type: every `Selector` row with 2+ entries** (pick) | Covers all 17 vanilla rows and modded sections at once; no names needed; the third adapter is about 15 lines because vanilla already has the setter | Touches row identity (below); tiny rows such as on/off ones get a ▦ too |
| C | B plus a settings file to exclude rows | Flexible | The mod has no settings today; nobody asked |

B. The 6 appearance rows go in the same release: they are the same rule and one small adapter, and splitting them
would repeat the game tests.

## Design

All in `src/r6/scripts/CPUIImprovements/CharacterCreator/`, pure rules in `GridTargets.reds`.

1. **Which rows:** `CCUI_GetsGrid(usesColorPicker: Bool, count: Int32) -> Bool` = not a colour-picker row and
   `count >= CCUI_MinGridEntries()` (2). `CreateEntry` uses it in place of `CCUI_IsGridSlot`, which is removed. The
   colour-picker test is vanilla's own condition (`gameuiAppearanceInfo` with `useThumbnails`).
2. **Third adapter:** `CCUI_EntryCount`, `CCUI_EntryName`, `CCUI_EntryLabel` gain a `gameuiAppearanceInfo` branch
   over `definitions`. `CCUI_Select` gains a branch calling `SetSelectedAppearanceDefinition`.
3. **Row identity:** `CCUI_RowKey(uiSlot, name) -> CName` = the `uiSlot` when it is set, else the option's
   internal name. It replaces the bare `uiSlot` in the four places listed above. For the nine current rows the key
   is their `uiSlot`, so tracking and favorite keys are unchanged.
4. **Key clash guard:** if a row's key is already held by a tracked row with a different internal name,
   `CreateEntry` leaves that row vanilla and writes one debug line. Rule: `CCUI_KeyIsFree(keys, names, key, name)`.
5. **Debug line per row** (debug builds only): `row <name> slot=<uiSlot> kind=<morph|switcher|appearance|color>
   entries=<n> grid=<yes|no:reason>`. This is the in-game evidence for every row.
6. Camera, apply, paging, search, pad and collapse code are already per-row and unchanged.
7. Docs: README and Nexus description say "every row you step through with ◁ ▷" in place of the table; changelog
   1.2.0; test sheet gets one line per newly covered row.

Size: about 60 lines of redscript changed, one new test file, docs.

## Base branch and what is needed first

F40 must sit on 1.1.2, not on master (1.1.1): it edits the same functions 1.1.2 edits, and 1.2.0 must not ship
without the Esc fixes. 1.1.2 is uncommitted, so the one thing needed from the user is **D284: commit 1.1.2 on
`camera-v2-1.1.2`**. Then: worktree `~/.mod-worktrees/cp-ui-improvements-F40`, branch `feature/F40-grid-all-rows`
from that commit. Whether 1.1.2 is released on its own before 1.2.0 doesn't change the build; recommended: release
it as tested, then 1.2.0. The other agent's worktree is not touched.

## Acceptance criteria

| # | Criterion | Check |
|---|---|---|
| 1 | Rule: colour rows and rows with fewer than 2 entries get no grid; all others do | offline `tests/grid_rows_test.py`, with mutations caught |
| 2 | Row key and favorite key for the nine current rows equal 1.1.1's | offline, same test, against the 1.1.1 strings |
| 3 | A row without `uiSlot` is keyed by name; a key clash leaves the second row vanilla | offline, same test |
| 4 | Compiles clean on 2.31, 2.5 and 2.51; all existing tests pass; `release-check.sh` passes | offline |
| 5 | Every vanilla `Selector` row with 2+ entries shows `◁ ▦ ▷`; for both body types | game, debug build: the per-row log lines, one screenshot of the list per section |
| 6 | For each newly covered row: grid opens with the right title and count, a pick changes V and the row label, ◁ ▷ step on from the pick | game: screenshot + `apply` log line per row; at least one row of each type in full, the rest open + one pick |
| 7 | Favorites saved with 1.1.1 are still there (hairstyle shows its 4); a favorite on a new row survives a restart | game |
| 8 | Colour rows and voice tone look and work as before; the nine old rows pass the existing sheet | game, existing checklist |
| 9 | A row added by another mod gets a grid | game if such a row is installed (the log lines show it); otherwise offline only, and the packet says so |
| 10 | Release zip works on 2.31, 2.5 and 2.51: "1.2.0 ready" logged, eyes + skin type grids open and pick, no redscript error | game, one launch per version |

## Test plan

Offline first: the new Python port and test, the existing tests, compile on all three versions
(`RS_VER` / `CP2077_DIR`), `release-check.sh`, and a rehearsal of the run script with `--fake`.

Game, hidden runs with the existing harness (`dist/evidence/harness/`), four launches in all:

1. 2.51, debug build: walk the list for both body types, then criteria 5-9. The run script gets a step that
   walks the rows in list order (to be written and rehearsed with `--fake` first).
2. 2.51, release zip: criterion 10, and quit from the menu so the log is complete.
3. 2.5 copy, release zip: criterion 10.
4. 2.31, release zip: criterion 10.

The game is restored to the build it held before each turn. Then the user's own hand check of the release zip.

## Risks

- A vanilla or modded row repeats a `uiSlot` among visible rows: the guard keeps it vanilla and the log names it;
  fix would be keying that row by name.
- Rows that appear and disappear with another choice (beard style, piercing colour): the ▦ follows the row's own
  visible state as it does today; checked in run 1.
- Body rows put the camera on the body while the grid covers the list on the right: same layout as today's rows,
  looked at in run 1.
- A ▦ on two-entry rows may look like clutter to some. It is one constant (`CCUI_MinGridEntries`) to raise.

## Amended after the first review, 2026-12-25

- **The rule runs whenever a row gets an option, not only when the list is built.** Vanilla builds the list once and
  then swaps options in place (`UpdateOption` -> `SetOption` / `ResetOption`). Lip Makeup, Penis Size, Pubic Hair Style
  and a modded hair row start with one entry and get more later; Beard Style drops to one with some beards. The row's
  `SetOption` and `ResetOption` are wrapped and report to the menu (`CCUI_OnRowOption`). A row that drops to one entry
  goes back to vanilla's ◁ ▷ look, and its grid closes if it is open.
- **Rows are tracked as rows**, with the key each one holds, instead of as options with a key and a name (design items
  3 and 4). `CCUI_KeyIsFree(keys, key, place)` replaces the version with names. The option always comes from the row
  itself, so a row left vanilla by the clash guard can't replace another row's option.
- **A minimized row** that gets its grid hides the new button with the rest (`OptionRowCollapser.Adopt`).
- **The title** (criterion 6) was blank because its box was lower than one line of its font (`CCUI_LineBox`).
- Skin type is a switcher in the game, not an appearance row. The appearance rows are scars, teeth and genitals size.

Added criteria:

| # | Criterion | Check |
|---|---|---|
| 11 | A row that gets two or more entries after the list was built has a working ▦ from then on; one that drops to one entry loses it; a minimized row shows its ▦ once expanded | offline `tests/late_grid_test.py`, and game: Lip Makeup, Pubic Hair Style, Beard Style |
| 12 | The grid shows its row's name as title | offline `tests/text_box_test.py`, and game: screenshot per row |
| 13 | The whole ▦ takes a click, also with Appearance Change Unlocker (local bug M6, the user's decision D407: fix before 1.2.0) | offline `tests/hit_areas_test.py`, and game: click map on the 2.31 copy, which has that mod |
