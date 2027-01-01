# Character Creator UI Improvements: in-game release testing

The offline checks (`scripts/release-check.sh`) cover compilation, compatibility and packaging. These tests need the running game. Use the build from `scripts/deploy.sh` (identical to `dist/CharacterCreatorUIImprovements-<version>.zip`), and restart the game after deploying.

Status key: **done** = observed working in the logs or reported during development; **todo** = not yet tested. The "done" rows were verified on the hairstyle-only build (then called Hair Grid), before the rename and before the grid covered more rows.

## General

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 1 | Startup: `[CCUIImprovements] Character Creator UI Improvements 1.0.0 ready` in `gamelog.log`, no redscript error popup | done | 2026-09-25 13:53:19: `[CCUIImprovements] Character Creator UI Improvements 1.0.0 ready`, no error popup. |
| 2 | Pick an entry from a grid, then CONFIRM: finalizes normally | done | Hair: 13:01 apply then "refinalize complete". Other rows reported working by the user ("it all works well"). |
| 3 | Favorites: star toggles, favorites sort first, notice fades, header count is per category | done | Confirmed in game by the user (2026-09-25, final build). |
| 4 | Favorites persist after a full quit and relaunch | done | Keys present in Codeware's `ScriptableServiceContainer.dat` after a clean exit (14:00:10) and reported working after relaunch. Old Hair Grid favorites were lost to the pre-release rename (not a user-facing issue). |
| 5 | New Game creator, real apartment mirror, ripperdoc, Character Customization Anywhere | done | Reported working by the user ("it all works"). |
| 6 | Male V | done | Reported working by the user ("it all works"). |
| 7 | Esc closes the grid; Enter/F don't confirm while it's open | done | Reported working by the user ("it all works"). |
| 8 | Gamepad: nothing breaks, arrows still work | done | Reported working by the user ("it all works"). |
| 9 | Tile text: long names end with "…" inside the tile, no overlap | done | Reported working by the user ("it all works"). |
| 9b | Paging: one or two pages shows `< PREV` / `NEXT >` only; more than two shows `FIRST` `‹` `›` `LAST`, and FIRST/LAST jump to the ends | done | Confirmed in game by the user (2026-09-25, final build). |
| 9c | Minimize: `[–]` on voice tone and on a normal row collapses it to a bare line (no frame) with name and value; `[+]` restores it. The collapsed row's arrows don't respond. The state survives reopening the menu and a restart. The list scrolls correctly with rows collapsed. Mirrors with Appearance Change Unlocker, which removes the voice row, still work | done | Reported working by the user ("it all works"). |
| 9e | Footer star (before CLOSE): toggles the current entry's favorite, shows gold/dim to match, the notice appears, and it follows the current entry after clicking a tile | done | Confirmed in game by the user (2026-09-25, final build). |
| 9d | Colors: the `[+]`/`[–]` toggle, tile/button/panel outlines and ‹ › chevrons are MainColors red (cyan outline on the current tile), not white | done | Confirmed in game by the user (2026-09-25, final build). |
| 10 | Rows *without* a grid (skin tone, hair color, eyes, eyebrows, …) look and behave vanilla | done | Reported working by the user ("it all works"). |
| 11 | Uninstall: delete the folder; the game starts and the creator is vanilla | done | Removed with `scripts/deploy.sh --uninstall`; the game started and the creator was vanilla (user, 2026-09-25). Reinstalled afterwards. |

## Per row
For each row, check that it shows `◁ ▦ ▷`, then open its grid. The title should match the row, the entry count should be right, and the current entry should be highlighted. Clicking a tile should change the model and the row label; ◁ ▷ should still work afterwards.

| Row | `uiSlot` | Kind | Status |
|---|---|---|---|
| Hairstyle | `hairstyle` | switcher | done |
| Mouth | `mouth` | morph | done (user-reported) |
| Nose | `nose` | morph | done (user-reported) |
| Jaw | `jaw` | morph | done (user-reported) |
| Ears | `ear` | morph | done (user-reported) |
| Cyberware | `cyberware_switcher` | switcher | done (user-reported) |
| Facial tattoos | `facial_tattoo_switcher` | switcher | done (user-reported) |
| Piercings | `piercings` | switcher | done (user-reported) |
| Eye makeup | `makeupEyes` | switcher | done (user-reported) |

## 1.1.0

Everything above still applies (re-check 1, 2, 5, 7, 9d and 10 on the 1.1.0 build). New in 1.1.0:

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 12 | Startup line reads `1.1.0 ready`, no redscript error popup | todo | |
| 13 | Page numbers: `<` numbers `>` in the footer; the current page is cyan; with more than 7 pages (e.g. hairstyle with CCXL hairs) the first, the last and the pages around the current one show, with "..."; clicking a number jumps there; `<` on page 1 goes to the last page | todo | |
| 14 | Mouse wheel over the grid pages it (up = previous) | todo | |
| 15 | Search: click the box, type part of a name (and of an internal name like `hx_`); the grid filters as you type, header reads "N of M options", favorites stay first, "No matches" for nonsense; X clears | todo | |
| 16 | Search keys: while typing, R / F / Enter don't randomize or confirm, and Esc leaves the box without closing the grid; a second Esc closes it. Enter leaves the box; a click on a tile leaves it and applies the tile | todo | |
| 17 | Search resets when opening another row's grid | todo | |
| 18 | Controller, list: A on a grid row (not on ◁ ▷) opens its grid with a focus on the current entry; A on ◁ ▷ still steps the row; LB / RB still switch the hovered row; A on rows without a grid does nothing new | todo | Check whether the pad drives a cursor or a row highlight in the creator, and report which. |
| 19 | Controller, grid: D-pad moves the focus; left / right past the page's first or last tile, and up / down past the top or bottom row, turn the page; A applies; LB / RB page; Y favorites and unfavorites (notice shows); B closes without leaving the creator; X / Y don't confirm or randomize | todo | Watch for the D-pad also moving the vanilla list under the grid. |
| 20 | Controller + mouse: after using the D-pad, a mouse click on a tile applies it (the focus ends); moving the stick's cursor over a tile moves the focus there | todo | |
| 21 | HUD Painter: with a non-default preset, the grid, page numbers, footer and `[–]` toggles use its colors (the search box keeps Codeware's own style); hover backgrounds keep text readable. Without HUD Painter, colors are as in 1.0.0 | todo | |

## 1.1.1

Fix for Nexus bug #1148379 (the row kept the old entry after a grid pick). Re-check 1, 2, 5 and 7 on the 1.1.1 build, on patch 2.5. New in 1.1.1:

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 22 | Startup line reads `1.1.1 ready`, no redscript error popup | pass | #138, patch 2.50, Codeware 1.21.4: `gamelog.log` 18:40:00 `Character Creator UI Improvements 1.1.1 ready` |
| 23 | Row follows a pick: open Hairstyle's grid, click a tile that isn't the current one. Behind the grid the row's label changes at once; the tile turns cyan and "current #" changes. Close: the row shows the picked entry | pass | #114 ("the Character Creator fix worked") and #138 (row sync passes), mirror via the Identity studio |
| 24 | Arrows step from the pick: after 23, ▷ once shows the entry after the picked one, ◁ once goes back to it; reopening the grid highlights what the row shows | todo | |
| 25 | Same as 23 and 24 on a morph row (Nose) and one more switcher row (Piercings or Cyberware) | todo | |
| 26 | 23 and 24 in the New Game creator and at a mirror or ripperdoc | todo | |
| 27 | Controller: A on a row opens its grid, D-pad to another tile, A applies: row label and highlight follow, B closes, the row keeps the pick | todo | |
| 28 | Pick, then CONFIRM: the character keeps the picked entry (check in a mirror or photo mode); the footer star still favorites the entry the row shows | todo | |
| 29 | Picking the same tile twice, and picking quickly one tile after another, leaves the row on the last pick with no stuck "busy" state (presets and RANDOMIZE still respond after closing) | todo | |
| 30 | Search keeps focus: open a grid, click the search box, type a 4-letter word at normal speed without clicking again. Every letter lands in the box and the grid filters after each. Repeat with the Identity studio's "game's own editor" open, where 1.1.1's first build lost the focus | pass | #138 with the Identity studio's "game's own editor"; user: "yes the Char Creator changes mostly worked except the zooming in and out when changing to random hairstyles" |
| 31 | Leaving the search still works: Esc leaves the box (grid stays, filter stays) and a second Esc closes the grid; Enter leaves the box; after either, R and F act on the menu again only once the grid is closed, and typing no longer goes to the box. A click on a tile leaves the box and applies the tile. X clears | todo | |
| 32 | Camera stays put: open the Hairstyle grid and click five different tiles, a few seconds apart, including modded hairs. The camera stays on V's head the whole time: no zoom out or in between picks. Same on Nose (stays on the nose view). After closing the grid, hovering other rows moves the camera as in vanilla, and a preset or RANDOMIZE goes to the default view | partial (#138) | Shipped in 1.1.1 as "reduces". User: "mostly worked except the zooming in and out when changing to random hairstyles" (Identity studio, game's own editor, mirror). The second hold goes to 1.1.2 (branch `camera-v2-1.1.2`) |

## 1.1.2 (camera hold v2, branch `camera-v2-1.1.2`)

Retest row 32 on the 1.1.2 build, then:

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 33 | Camera, same as 32 with the controller and a long jump: pick a vanilla hair, then a modded hair at the end of the list, then back, 10 picks in all; with the DEBUG build, `gamelog.log` shows `camera:` lines, and any `preview went to <view>` other than `UI_Hairs` is followed by `put back on UI_Hairs` | partial (#708, mouse, patch 2.51; #709, the user by hand on 2.51, 2026-12-25: "the camera worked as expected.", 6 hair changes all on the hair view). The put-back was never needed, so not seen working; controller open | 21 changes, the camera never strayed, so no put-back was seen. Controller: todo |
| 34 | Vanilla unchanged with the grid closed: ◁ ▷ on Hairstyle keep the camera on the hair; hovering Eyes / Nose moves it there; RANDOMIZE goes to the default view and still works (presets too, in New Game) | todo | |
| 35 | Esc with the pointer on a tile, a favorite's star, a footer button, the search box (not typing) and the dimmed area over V: one press closes the grid each time, and the game never asks to leave the creator | pass (#708, patch 2.51) | 1.1.1 fails on a tile (#700, patch 2.51, 3 of 3) |
| 36 | Esc while typing in the search box, with the pointer on the box and then on a tile: the first press leaves the box, grid and filter stay; the second closes the grid | pass (#708, patch 2.51) | 1.1.1 closes the grid at once (#700, patch 2.51, 3 of 3). Covers row 31's Esc part |
| 37 | Startup line reads `1.1.2 ready` on patch 2.51, no redscript error | pass (#708, DEBUG build) | The release build's line wasn't captured: the game was killed. Patch 2.5, release build: pass (#715) |

## 1.2.0 (F40: a grid on every Selector row)

Rows 10 and the "Per row" table above describe the nine-row builds. From 1.2.0 only the color rows and voice tone have no grid. Use the DEBUG build for 38-41: each row writes `row <name> key=<row key> slot=<uiSlot> kind=<...> entries=<n> current=<i> grid=<yes|no:reason>` to `gamelog.log` when the list is built.

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 38 | Every row with ◁ ▷ and two or more entries shows `◁ ▦ ▷`, for both body types; the log has one `row` line per row and `grid=yes` on each of them; no `key is taken` line | pass (#887, patch 2.51, DEBUG build) | Feminine body: 50 `row` lines, 27 `grid=yes`, and the walk found and opened a ▦ on all 27 (26 in `a2`, Nose in `a1`). Masculine body: 52 lines, 27 `grid=yes` (beard and beard style among them). No `key is taken` line. 2.31 (DEBUG build, masculine): 28 grid rows. Logs: `dist/evidence/q887/a2/ccui-body1.log`, `ccui-body2.log`, `d3/d3.log` |
| 39 | Each newly covered row: the grid opens with the row's title and entry count, a pick changes V and the row label, ◁ ▷ step on from the pick. In full for one morph row (eyes), one switcher row (eyebrows) and one appearance row (Facial Scars or Teeth; Skin Type turned out to be a switcher); open and one pick for the rest | pass in part (#891, patch 2.51, DEBUG build, masculine body) | All 27 grid rows, Beard Style included: pick, close, one ▷, reopen; the log reads the pick plus one on each (rows with two entries wrap to the first), and the entry count matches the row. V visibly changes on Eyes, Eyebrows and Beard Style (`m_full_rows.png`, `m_beardstyle.png`) and on Teeth: white before, gold after the pick and the step (`w17_1open.png`, `w17_5reopen.png`). Facial Scars (#896): V's face shows a different scar for 02, 03 and 05 (`q896/a1/m_scars.png`). The title was blank; fixed after `ee06d1be`, see row 45. Logs: `dist/evidence/q891/a1/stepcheck.txt`, `rowcheck.txt` |
| 40 | Favorites saved with 1.1.x are still there (same count in the Hairstyle header); a favorite set on a new row is still there after a restart | pass (#887, patch 2.51) | Hairstyle header reads "264 options · 5 fav" with the five favorites saved under 1.1.x (`a1`). A favorite set on a new row (a modded cyber neck row) in one launch was there in the next: "2 options · 1 fav" (`a2`) |
| 41 | Color rows and voice tone look and work as before; rows that appear or change with another choice (beard, piercings) keep a working ▦ | pass (#887), in part | Color rows: the walk left every one alone and none has a `grid=yes` line. Voice tone is not built as a list row and has no `row` line at all. Rows that get entries only after another pick (Lip Makeup, Pubic Hair Style) had NO ▦: found by the review in `q891/a1/w20_0row.png` and `q887/a2/w48_2closed.png`, fixed after `ee06d1be`, see row 44. Beard Style, which depends on Beard: with Beard 01 the game marks it UNAVAILABLE and its ▦ goes with the arrows (`c1/w12_0row.png`); with Beard 02 it opened, picked and stepped (#891, `w12_*.png`) |
| 42 | A row added by another mod has a grid | pass (#887, patch 2.51, 2.5 and 2.31) | Three modded rows per body on 2.51 and 2.5 (a cyber neck row, an eyes row, heterochromia); on the feminine body also a hair row, which had its 35 entries from the start; on 2.31 an eyes row and a head cyberware row. All opened and picked. A cyber spine row on 2.31 opened too (no pick tried) |
| 43 | Release zip on patch 2.51, 2.5 and 2.31: `1.2.0 ready` in the log, the Eyes and Skin Type grids open and pick, no redscript error | pass (#896 and #897, release zip `36ee7444`) | Every grid row opened, picked and stepped: 30 on 2.51, 30 on 2.5, 31 on 2.31. The nine 1.1.2 checks 9 of 9 (`q897/c1`). Before that with `ee06d1be` (#887): 2.51: `1.2.0 ready`, 17 of 17 (the 9 Esc / paging / pick checks of 1.1.2 plus the first 8 rows, Skin Type and Eyes among them), `b1`. 2.5: ready, 27 of 27 grid clicks on the masculine body, Skin Type and Beard among them (Eyes was not in that walk), `c1`. 2.31: ready, 34 of 44 grid clicks, Skin Type, Eyes and Beard among them; the 10 misses are the dead spot below, `d1`, `d2`. Compile log: 0 errors on each. No crash report |
| 44 | A row that gets entries only through another row: Lip Makeup before a lip makeup style has no ▦, after one it has, and the grid opens, picks and steps. Same for Pubic Hair Style after Genitals. Beard Style with Beard 01 shows vanilla's UNAVAILABLE with two cells, with Beard 02 the ▦ is back and works. Lip Makeup minimized before the style is picked, then expanded: the ▦ shows and works | pass (#896, patch 2.51, release zip `36ee7444`, masculine body) | Lip Makeup by hand: minimized while UNAVAILABLE, style stepped, expanded: ▦ there, 38 options, pick, step, reopen all right; style back to OFF: ▦ gone (`L1`-`L9`). Penis Size and Pubic Hair Style opened, picked and stepped in the walk (`w29`, `w30`); neither had a grid in #891. Beard Style opened after Beard 01 and then 02 (`w13`); its UNAVAILABLE look under Beard 01 was below the screen edge, not pictured. `dist/evidence/q896/a1/` |
| 45 | Every grid shows its row's name as title, long modded names cut with dots | pass (#896, #897, patch 2.51, 2.5 and 2.31) | Every grid shows its title, on first open and on reopen: `m_titles.png` in `q896/a1`, `q897/c1`, `q897/d1`. No name in this list was long enough to be cut, so the dots were not seen |
| 46 | The whole ▦ takes a click, its upper middle too: with Appearance Change Unlocker (the 2.31 copy has it) and without it (2.51, 2.5) | pass (#896, #897, release zip `36ee7444`) | 2.31 with that mod: 25 of 25 (`q897/d1/run-probe.out`). 2.51 and 2.5: 9 of 9 on the upper part. Failed up to `d164ef8` with that mod, see below. Offline: `tests/hit_areas_test.py` |

Local bug M6, found in #887 and not from 1.2.0 (the released 1.1.2 does the same): on the 2.31 copy the upper middle of a row's ▦ took no click; the lower half and the sides did. Click maps: `dist/evidence/q887/d5/run.log` (1.2.0) and `d6/run.log` (1.1.2). It isn't the game version. That copy has Appearance Change Unlocker, whose archive replaces `character_creation_step_2.inkwidget`; its row has a third invisible click area, `hitAreaMiddle` (100 x 170, top centre), that reaches 38 units into the ▦. That area gives every point of both click maps. Vanilla's row has no such area and is the same on 2.31, 2.5 and 2.51. Fixed in `5ba87b5`, shown in #897.

## 1.3.0 (F56: a search bar above the options list)

Hidden launches of `tests/ingame/F56/run.sh`; each answer with its numbers is in `answers.json` of the launch's folder under `dist/evidence/F56/` (git-ignored). Launch 3 (#1038, zip `75c257b3`) asked everything; launch 4 (#1043, zip `eafad77a`) asked again only what the new shade of red can change. The two zips differ in one line of `OptionSearch.reds`, the bar's two fill strengths.

| # | Scenario | Status | Evidence / notes |
|---|---|---|---|
| 47 | The bar is the first thing on the right, in line with the rows, and as dark as their arrow cells; lighter under the pointer, a bright frame while typing | pass (#1043, patch 2.5) | Edges within 1 pixel of the first row's; red of the fill 77 against the arrow cells' 78, 94 hovered and typing, frame 114 / 127 / 212. `look4/states.png`. Failed in #1038 (105 against 79) |
| 48 | "hair" leaves exactly the rows with hair in their name, "háïr" the same ones; X brings all back, while typing and after Esc | pass (#1043; accents #1038, patch 2.5) | 8 of 51 rows, 51 of 51 after X |
| 49 | 1, 3 and 4 rows left: no sideways jump, no overlap; no match: a line under the bar | pass (#1038, patch 2.5) | 0.0 sideways, `3_rows_*.png`, `4_none.png` |
| 50 | F, Enter, R, Q, E, A, D typed with the pointer on a row's arrow and on RANDOMIZE: V, rows and view unchanged, every letter in the bar | pass (#1038, patch 2.5) | "QWERFAD", 0 turns; F and Enter don't press the button under the pointer |
| 51 | On a filtered row: ▦ grid, color picker, minimize. The bar is gone while the picker is open | pass (#1038, patch 2.5) | Picker 12 of 12, minimize 4 of 4 |
| 52 | R (randomize) with a filter on: the same rows stay | pass (#1038, patch 2.5) | |
| 53 | Esc once leaves the bar and keeps the filter, Esc again is the game's own question | pass (#1038, patch 2.5) | |
| 54 | Controller: the D-pad goes over the shown rows only | pass (#1038, patch 2.5) | Virtual controller |
| 55 | In a grid's search box Q / E don't turn V, and Enter leaves it with the pointer on it | pass (#1038, patch 2.5) | |
| 56 | Speed: nothing runs while nobody types; at most 1 ms a key and a click; no slow frames while typing | pass (#1038, #1043, patch 2.5), first click just over | 0 calls in 60 s. No cost found in the frame time, measured no finer than 0.11 ms. A key 0.39 ms. A click 0.76 ms (median of 12); the very first of a session 1.05 ms (#1043) and 1.42 ms (#1038, another program busy). Frames with a key +0.54 ms in the middle |
| 57 | Rows 47, 48 (without accents) and a key's and a click's time on patch 2.31, masculine body, without Appearance Change Unlocker | pass (#1139, #1140, zip `64c73dc7`) | Edges within 1 pixel, 4 of 54 rows for "hair", 54 of 54 after X, a key 0.30 ms, a click 0.44 ms (median of 12), the very first 4.39 and 0.85 ms. Frames while typing over the limit twice with other programs busy (#1139), within it twice with little beside the game (#1140: -0.26 and +0.33 ms). 1.1.2's nine checks: 9 of 9 (#1140). With that mod up to 2.3.2 there is no bar (#1138) |
| 58 | By hand on patch 2.51: "hair", change an option, Esc, X, fast typing; favorites and minimized rows from 1.2.0 still there; a mirror and a ripperdoc | the user's verdict on `eafad77a`, 2027-01-01: "yes it's good let's release"; single points not named | `eafad77a` installed 2026-12-28 17:52, `64c73dc7` 2027-01-01 18:42 |
| 59 | F and Enter typed with the pointer on NEXT: the page isn't finished, the letters stay in the bar | pass (#1138 patch 2.5, #1139 patch 2.31, zip `64c73dc7`) | Enter's click reached the page and was held back; F sent it none |
| 60 | Controller's A on a color row while the bar is in use: the picker opens, and after it V can be turned | pass (#1138, #1139, zip `64c73dc7`) | Opened at the first press, Q turned V |
