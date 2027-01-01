# F56: Search bar above the options list

Status: approved by the user 2026-12-28 (D569). Date: 2026-12-28. Base: master f6af8a5 (1.2.0 + idea entry). Nothing is built.
Drawing: `F56-option-search/overview.png` (one picture per state beside it, `index.html` is the source).

## Intent

The user: "we need to add a search filter at the top. it should be the first thing on the right side allowing users to
filter the features they want to change, for example if i input "hair" it will only show me hair related options. this
search needs to be fast and not affect performance whatsoever. and the input bar needs to fit the game aesthetics and
not stand out from the rest of the menus"

## What the player gets

A bar under CUSTOMIZE YOUR LOOK, as wide as the rows, that stays put while the list scrolls. Click it, type, and only
the matching rows stay. X or an empty text brings all rows back.

## Goals, non-goals, anti-goals

Goals: the quote above, in every place the appearance list appears, for vanilla and modded rows.

Not included: a hotkey to jump into the bar; search inside the grids' entries from this bar ("which hairstyle is
called Frost": each grid has its own search); hand-made synonyms; remembering the text between openings; a match
counter; an on-screen keyboard; typo tolerance; restoring the old scroll position; a setting to hide the bar.

Anti-goals: no script work while nobody types; no row created, removed or reordered; no `@replaceMethod`; no widget
file replaced; no blue field in the red menu.

## What exists

Paths: MENU = `kb/src/vanilla-scripts/cyberpunk/UI/fullscreen/pregame/characterCreationBodyMorphMenu.swift`, ROW =
`characterCreationBodyMorphListItem.swift` beside it, TI = `kb/src/codeware/scripts/UI/TextInput/TextInput.reds`, WIDGET =
the game's `character_creation_step_2.inkwidget`, read as JSON from the copy in
another project of ours (`nightmap`). That copy's game version isn't recorded.

- **List:** `InitializeList` (MENU:893) empties `m_optionsList` and adds the voice tone row (new game only) and one row
  per active option through `CreateEntry` (MENU:933): `ColorPicker` or `Selector`. There are no headings. Logged on
  2.51: 50 rows for a feminine and 52 for a masculine V, three of them modded, plus voice tone.
- **Rows are found by position.** `RefreshList` (MENU:326) updates child `i` with option `i`; `UpdateVoiceOverWidget`
  (MENU:348) uses child 0. So the bar can't be a child of the list, and rows must be hidden, never taken out.
- **Rows don't come and go after that.** Another choice swaps the option inside a row or marks it UNAVAILABLE
  (`UpdateOption`, MENU:460). Only `InitializeList` rebuilds. Preset mods call it too.
- **This mod's changes:** ▦ button, minimize button (`OptionRowCollapser`, changes a row's height), camera hold, the
  pad's A on a row (`PadNav.reds`). It has no category jumps.
- **Layout (WIDGET):** `GroupListArea` holds the title and `Wrapper`. `Wrapper` (top margin -95) holds `ScrollArea` and a
  100 wide, 1430 high `slider`, which sets the visible height. Rows are 964 x 204, their frame 913 wide. There is about
  40 units between title and list, so a bar needs room made for it.
- **Trap:** the scroll controller has `autoHideVertical = 1` and `slider` has `affectsLayoutWhenHidden = 0`. When a short
  result hides the scrollbar, `Wrapper` would lose 100 units of width and the rows would jump to the right.
- **Names:** `option.info.localizedName`, `info.name`, `info.uiSlot`. In the user's list some modded rows are shown only
  as "OFF", so the shown name alone can't find them.
- **Idle cost in Codeware:** every `TextInput` starts an endless 1/60 s animation that calls script on each loop, focused
  or not (`RegisterHoldTick`, TI:163; `OnHoldTick`, TI:460). Used as it is, it breaks "not affect performance".

## Approaches

| | Approach | For | Against |
|---|---|---|---|
| A | **Own bar above the scroll area, rows hidden with `SetVisible`** (pick) | Always in reach; positions stay valid; nothing rebuilt | The list gets 110 units shorter (about half a row) |
| B | Bar as first row of the list | No layout change | Scrolls away; breaks position lookups above |
| C | Bar beside the title | List keeps its height | Collides with longer titles in other languages; not in line with the rows |

The game's own text field (`inkTextInput`) is `importonly`: it can't be created from script, only spawned from another
menu's file (the mod browser's), which isn't confirmed on 2.31. Codeware's `TextInput`, already used by the grids, does
the typing.

## Design

New file `OptionSearch.reds`, small hooks in `MenuHooks.reds`.

### Bar and layout

- `CCUISearchBar extends TextInput`. One instance per menu, made once after the first `InitializeList`, added as the last
  child of `GroupListArea` (game animations can address widgets by child position, so nothing goes in between).
- 913 x 90 at the rows' left edge, where the list starts today. `Wrapper` moves down 110 and `slider` gets 110 shorter,
  so the bottom edge stays. `slider.SetAffectsLayoutWhenHidden(true)` removes the sideways jump.
- If a widget it needs is missing (another mod's version of the file), there is no bar, one log line, and the list
  stays as it is.
- Hidden while the game's colour picker is open: its title sits at the same height. Covered by the grid like the rows.
- Clicks are ignored while the menu's input is off (leave question).

### Looks

Copied from the ▷ cell in WIDGET, `option_list/.../buttons/Right`: `BackGround` = `atlas_shapes_sync.inkatlas#cell_bg`
tinted `CharacterCreation_Core.PrimaryBackground`, `Border` = `#cell_fg` tinted `CharacterCreation_Core.Forground`. The
colour picker's `close_btn` in the same file uses the same pair at 90 high. Both are bound to
`character_creation.inkstyle`, so they change with whatever recolours the rows.

- Text: Rajdhani Medium 50, `MainColors.Red`, upper case, like the row names. Placeholder: the game's own word for
  "Search" (`UI-Modio-FiltersSorting-Search`), or "SEARCH" where that text doesn't exist.
- Hover: a lighter fill. In use: lighter fill, `MainColors.Red` frame, caret. No blue frame, unlike the grid's box.
- X on the right only while there is text.

**Corrected after launch 1 (28 Dec):** those two colours came out much brighter (line) and darker (fill) than the rows. A
row's frame is a see-through picture (`cell_option_idle`) tinted `MainColors.Red`, with a clear edge of about 10 units. So the
bar uses `MainColors.Red` too: line 0.15 (full while typing), fill 0.02 and 0.04 under the pointer and while typing (0.055 and 0.11 until launch 3, which showed it too bright); and it
sits 10 units further right. The numbers come from launch 1's picture: the game mixes see-through colours by light.

### What matches

- Text searched per row: the name the player sees, plus the game's internal `uiSlot` and `name`. The internal names are
  English in every language, so "hair" works in any of them, and they find modded rows shown as "OFF".
- Every typed word has to occur somewhere in that text: "hair col" finds HAIR COLOR. Part of a word is enough, so
  languages without spaces work.
- Upper and lower case are equal. Accents are ignored for Latin letters ("labios" finds "lábios"), and ё = е.
- Voice tone uses its label (`LocKey#23208`) and "voice tone". A row type the mod doesn't know hides during a search.

Run offline over 44 names (the modding wiki's list and slots plus two modded ones; not the game's own text file):

| Typed | Rows left |
|---|---|
| hair | Hairstyle, Hair Color, Pubic Hair Style, Pubic Hair Color, a modded hair row shown as "OFF" |
| brow | Eyebrows, Eyebrow Color |
| makeup | all eye, lip and cheek makeup rows, and Blemishes (the game files it as makeup) |
| color | the 12 colour rows, and Skin Tone (its internal name is skin_color) |
| ear | Ears, and the three Beard rows (b-ear-d) |

**"hair" doesn't bring up eyebrows, beard or eyelashes.** What is shown then always contains what was typed, no word
list has to be kept in 19 languages, and "brow", "beard" and "lash" are as short. The price: in a language where
Hairstyle and Hair Color share no word, the local word finds only one of them, while "hair" finds both.

### Behaviour

- **Each change:** set visibility only on rows whose state changes, scroll to the top.
- **No match:** `No matches for "xyz"` under the bar, as in the grids.
- **Clear:** X, or deleting the text. Then the full list from the top.
- **Minimized rows** are found and stay minimized. **UNAVAILABLE rows** are found and stay UNAVAILABLE.
- **Another choice changes a row:** visible rows stay as they are; names are read again when the player next enters the bar.
- **The list is rebuilt** (preset mods): the text stays and is applied to the new rows once.
- **The row under the pointer gets hidden:** its hover marks are cleared. Otherwise a stuck
  `m_isPrevOrNextBtnHoveredOver` blocks F (`IsOptionHoveredOver`, MENU:814), and the pad's A could open a hidden grid.
- Text is gone when the menu closes.

### Keys

While the bar is in use:

| Key would | Comes in through | Held off by |
|---|---|---|
| R randomize, F confirm | menu `OnButtonRelease` (MENU:781) | the mod's existing wrap, same rule as in the grids |
| A / D step the row under the pointer | `OnShortcutPress` (ROW:284, 600) | a global `OnPreOnRelease` callback marks it handled; both check `IsHandled` |
| R with the pointer on RANDOMIZE | `OnRandomize` (MENU:576), which doesn't check | a wrap that returns while typing |
| Q / E turn V | `OnAxisInput` (`entityPreviewGameController.swift:39`) | the game's own switch, `SetInputDisabled(true)` on the preview, as its leave question does |
| R with the pointer on the bar clears the text | `OnReleaseKey` (TI:473) | overridden in `CCUISearchBar` |

- The global callback is added at the first click in the bar and removed in `OnUninitialize`. While nobody types it returns at once;
  it is called per key or button release, not per frame.
- The focus and key handling is one class for the bar and the grids' search box (`SearchFocus.reds`). So the grids' box gains the same:
  Q / E no longer turn V while typing there, and Enter also leaves it with the pointer on it.
- Esc leaves the bar and keeps the filter; the next Esc is the game's own (asks to leave). Enter or a click elsewhere
  leaves it too, and that click works as usual.
- If another mod takes the focus away, the bar takes it back (`CCUI_KeepsSearchFocus`, used in the grids since 1.1.1).
- **Controller:** nothing changes for the D-pad, which skips the bar. The stick's pointer can reach the bar and its X; A
  enters it, B leaves it. Typing needs a keyboard, or Steam's on-screen one (untested).

### Speed

| When | Script work, worst case for 100 rows (the user has about 53) |
|---|---|
| Creator open, bar not used | none. The hold tick is overridden to run only while a key is held. The bar adds about 6 drawn widgets |
| Creator opens | one bar is built, 2 layout values are set. No names are read |
| Each time the player enters the bar | 100 names read and joined into one text, 1 `UTF8StrLower`, about 50 `StrReplaceAll` for accents, 1 split |
| Each change of the text | at most 100 searches per typed word, at most 100 `SetVisible`, 1 scroll call |
| While a key is held down in the bar | Codeware's hold tick, one short call per 1/60 s, for repeating it |

`UTF8StrLower` costs about 95 µs a call whatever the length (measured by the wardrobe mod, `WardrobeTabs.reds:472`), hence
one call for all names: about 0.1 ms, where one per row would be 5 ms. The other costs are not measured yet.

**Measuring:** in one launch, with a test probe that takes the bar out of the menu and puts it back. Frame times with the
creator open and untouched, bar off / on / off / on; and the script time per key and per first click, timed from a CET test
probe as the wardrobe mod did. The release has neither switch nor probe.

## Compatibility

- **Places:** new game, mirror and ripperdoc use the same menu class with an edit mode (`m_editMode`, MENU:114), so one
  hook covers them and both bodies.
- **Game versions:** one file for 2.31, 2.5 and 2.51. The methods used exist in the Codeware copy of the kb and the older
  one another mod keeps; compiling on all three decides.
- **Modded rows** come through the same `CreateEntry` and are found by name or slot.
- **Appearance Change Unlocker** replaces WIDGET: the bar finds its places through the menu's own references. To be checked
  against its file.
- **V's Preset Manager** wraps the same functions and passes through. Its panel is on the left.

## Acceptance criteria

| # | Criterion | Check |
|---|---|---|
| 1 | Matching: words, parts, case, accents, internal names, unknown rows | offline `tests/option_search_test.py`, with deliberate mistakes caught |
| 2 | Hidden rows keep their position; every `RefreshList` update hits its own row with a filter on | offline model, then game: preset with "hair" typed |
| 3 | No key reaches the menu while typing; Esc, Enter, click and a stolen focus behave as above | offline, extending the `escape` and `search_focus` models |
| 4 | Compiles on 2.31, 2.5 and 2.51; all tests and `release-check.sh` pass | offline |
| 5 | The bar is the first thing on the right, in line with the rows, list bottom unchanged | game: screenshot beside the drawing |
| 6 | "hair" leaves the hair rows; no sideways jump with 1, 3 or 4 rows; X brings all back | game: screenshots |
| 7 | "qwerfad" typed with the pointer on a row's ▷ and on RANDOMIZE: V, row and camera unchanged, all 7 letters in the bar | game |
| 8 | ◁ ▷, ▦ grid, colour picker and minimize work on a filtered row; the bar is gone while the picker is open | game |
| 9 | Idle: no call into the search; median frame time with the bar minus without it is no larger than the difference between the two "off" stretches | game, frame log |
| 10 | Script time at most 1 ms per key and per first click; no key causes a frame over 4 ms longer than the median | game, probe and frame log |
| 11 | Mirror and ripperdoc show the bar and filter; Esc there leaves the bar first | game |
| 12 | Works on 2.5 and on 2.31 with Appearance Change Unlocker | game, before the release |

## Test plan

1. Offline: tests 1-4, plus the layout sums from the widget file of each version.
2. One launch on 2.51 for 5-10 and the new-game half of 11.
3. The user tries it by hand: type "hair", change the hair, clear with X; type with R, F, Q, E, A and D in the word; Esc once
   and twice; look at the bar next to the rows; a mirror and a ripperdoc.
4. Before a release: 11 and 12 with the release zip.

## Checked in the game's files (2026-12-28, 10:50)

- `character_creation_step_2_animations.inkanim` (the same in 2.31, 2.5 and 2.51): nothing moves `Wrapper`. The intro and
  outro move the whole menu or fade `GroupListArea`, bar included; `option_list_hide` / `_show` only scale and fade
  `ScrollArea` and `slider`. The bar's room comes from `Wrapper` as planned.
- WIDGET: 2.5 and 2.51 are identical. 2.31 differs in the list: `ScrollArea` 2020 wide with the rows 1010 in, against 1000
  and 0, so its rows sit 10 units further left. The bar works its place out from these numbers (`CCUI_SearchBarRight`: 175
  and 165). Appearance Change Unlocker has 2.31's numbers and the same row size.
- `character_creation.inkstyle` (the same in all three) has both colors the bar uses. "Search" exists as
  `UI-Modio-FiltersSorting-Search` in English, German and Portuguese.
- Not read: how `atlas_shapes_sync.inkatlas` stretches `cell_bg` to 913; the launch's pictures show it.

## Risks

- **Scroll area after hiding rows:** whether the game recalculates it by itself is unproven. Minimizing rows already
  changes the list's height without trouble, but never below one screen. First thing to look at in the launch.
- `option_list` has 600 units of empty space at its end, so four or more rows still scroll a little into nothing.
- **Chinese, Japanese, Korean:** whether an input method reaches the field is unknown. Pasting and English words should
  work.
- With the game's larger text setting the rows' names grow and the bar's text doesn't.
- The drawing's rows are redrawn by hand over a real screenshot; the exact shades come from the game's style file.

Size: about 250 lines of redscript, two test files, docs.
