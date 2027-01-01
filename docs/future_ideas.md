# Future ideas

## F40: Selection grid for the remaining creator rows
Status: shipped in v1.2.0 (2026-12-26; spec: docs/superpowers/specs/2026-12-25-F40-grid-for-remaining-rows-design.md)
Logged: 2026-12-25

The user's words: "let's implement the missing grids right now"

Context: Nexus bug #1187864 ("selection page missing for some parts") and the mod page comments asking for a grid on
eyes, eyebrows, skin type and modded sections. The Nexus reply posted 2026-12-25 says the request is noted.

## F56: Search filter at the top of the options list
Status: built and tested, ready for release in v1.3.0 (packet: docs/releases/v1.3.0.md; spec: docs/superpowers/specs/2026-12-28-F56-option-search-design.md)
Logged: 2026-12-28

The user's words: "for Character Creator UI Improvements we need to add a search filter at the top. it should be the
first thing on the right side allowing users to filter the features they want to change, for example if i input "hair"
it will only show me hair related options. this search needs to be fast and not affect performance whatsoever. and the
input bar needs to fit the game aesthetics and not stand out from the rest of the menus"

## The grids' search box: no timer while nobody types
Status: idea (found while building F56; the lead's decision 2026-12-28: write it down, don't fix it in F56)
Logged: 2026-12-28

Codeware's `TextInput` starts an endless 1/60 s animation that calls script on every loop, for the repeat of a held key.
The grids' search box (since 1.1.0) lets it run for as long as the appearance menu is open, also with the grid closed. F56's
bar runs it only while a key is down (`CCUISearchBar.RepeatWhile`, `OptionSearch.reds`); the box could do the same.
Measured in F56's launch 3 (#1038, patch 2.5, creator open, nobody typing): 185 calls a second, at most 8.45 us each with the test's counter on,
so at most about 1.6 ms of script a second.

## The search bar with the old Appearance Change Unlocker (up to 2.3.2)
Status: idea (found in F56's turn #1138; the lead's decision 2027-01-01: 1.3.0 goes without it, the page text says so)
Logged: 2027-01-01

That mod, up to 2.3.2, brings its own copy of the creator's page from 2022. The scrollbar is in it, but the menu's links `slider` and
`scrollWidget` are empty. `CCUI_UpdateSearch` looks for the bar's place through `slider`, finds none, writes "no search bar: ..." to the
log and leaves the page as it is. Our lookup, run offline on the unpacked page files:

| Page file | 1.3.0 | With the fix |
|---|---|---|
| 2.31, the game's own | found, 175 from the right | same |
| 2.5 and 2.51 (the same file) | found, 165 | same |
| Appearance Change Unlocker 2.0.5 and 2.3.2 (the same archive) | not found | found, 175 |

3.1.3, 3.2.1 and 4.1.9 have no page file. An update by hand can leave the old archive behind.

Fix, only in `OptionSearch.reds`: when a link is empty, take the scrollbar (`slider` beside the list's scroll area) and the scroll controller
(on the area around both) from the list's own parents. The second one is needed too: without it the list wouldn't jump to its top while
typing. With it set, the wheel should also stop scrolling the list behind an open grid there. To come with it: an offline test that runs the
lookup on the page files of 2.31, 2.5 / 2.51 and the old unlocker, and one launch on 2.31 with that mod.

## Search bar: a click outside while F is held down
Status: idea (found by reading in 1.3.0's second review, 2027-01-01; not seen in a game)
Logged: 2027-01-01

Hold F in the bar, click outside it, then let go of F: the click leaves the bar at once (`CCUISearchFocus.MouseDown`), so F's release comes when
nobody types any more (`OnEarlyRelease` returns at `!this.m_typing`) and can finish the page. Same for the other keys the menu listens to. Fix:
remember the keys that went down while typing and hold back their release too, also after the bar was left.
