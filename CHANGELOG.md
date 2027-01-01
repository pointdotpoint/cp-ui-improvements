# Changelog

## Character Creator UI Improvements 1.3.0

- New: a search bar above the options list. Type "hair" and only the rows with hair in their name stay; X, or an empty box, brings them all back.
  - It finds rows by the name you see and by the game's internal name, so rows from other mods that only show "OFF" are found too. Internal names are English in every game language.
  - Part of a word is enough, several words narrow it down ("hair col"), and upper case and accents don't matter.
  - Everything on a filtered row works as before: the arrows, the grid, the color picker, minimizing.
  - Esc, Enter or a click elsewhere leaves the bar and keeps the filter. While you type, the menu's own keys (F, R, Q / E, A / D) are held off.
  - While you don't type, the bar runs no script.
- Changed: while you type in a grid's search box, Q and E no longer turn V.
- Fixed: Enter now leaves a grid's search box also while the pointer is on it.
- Favorites and minimized rows saved with earlier versions are kept.
- Tested on game patch 2.51 (redscript 0.5.32, Codeware 1.23.0), 2.5 (Codeware 1.21.4) and 2.31 (redscript 0.5.31, Codeware 1.20.5).

## Character Creator UI Improvements 1.2.0

- New: every row you step through with ◁ ▷ now has the grid, not just nine of them. That adds eyes, eyebrows, beard, lip and cheek makeup, blemishes, skin type, facial scars, teeth, nails, body tattoos, body scars and the other body rows. Favorites, search and paging work on them the same way.
- Rows that only get something to choose through another row, such as lip makeup after a lip makeup style, get the grid at that moment.
- Rows added by other mods get the grid too, with nothing to configure.
- Not changed: color rows keep the game's own swatch grid, and rows with a single entry have nothing to open.
- Fixed: the grid's title, the name of the row it belongs to, was blank.
- Fixed: with Appearance Change Unlocker installed, the upper middle of a row's ▦ took no click.
- Favorites saved with earlier versions are kept.
- Requested in Nexus report #1187864 and in the comments.
- Tested on game patch 2.51 (redscript 0.5.32, Codeware 1.22.3), 2.5 (Codeware 1.21.4) and 2.31 (redscript 0.5.31, Codeware 1.20.5).

## Character Creator UI Improvements 1.1.2

- Fixed: Esc did nothing while the pointer was over a tile, a button or the dimmed area around the grid. It now closes the grid wherever the pointer is; so do B on a controller and a right click.
- Fixed: Esc in the search box closed the whole grid. It now only leaves the box (the filter stays); a second Esc closes the grid.
- Changed: more is done against the camera zooming out and back in on some hairstyle picks. While a grid is open, the rows under it no longer move the camera, and if something else moves it, the mod asks for that row's view again. In testing on 2.51 the camera stayed on V's head through 21 hairstyle changes. It never strayed there, so asking for the view again hasn't been seen working yet. With the grid closed the camera works as in the base game.
- Tested on game patch 2.51 (redscript 0.5.32, Codeware 1.22.3) and 2.5 (Codeware 1.21.4). Also compiles on 2.31.

## Character Creator UI Improvements 1.1.1

- Fixed: after picking an entry in a grid, the row in the list could keep showing the old entry, and ◁ ▷ stepped on from the old one (Nexus bug #1148379). A pick now goes through the row itself, exactly like a ◁ ▷ step, instead of waiting for the game to report the change back.
- The grid's highlight, "current #" and footer star follow the row, so the grid and the list always agree.
- Fixed: the grid's search box could lose focus while typing when another mod clears the menu's focus (seen with a character studio mod open in the game's own editor). The box now takes the focus back until you leave it with Esc, Enter or a click elsewhere.
- Changed: while a grid is open the mod keeps asking for that row's camera view (V's head for hairstyles), which reduces the camera zooming out and back in between picks. Some hairstyle picks can still zoom it; a fuller fix is being tested for 1.1.2. With the grid closed the camera works as in the base game.
- Tested on game patch 2.5 (redscript 0.5.32, Codeware 1.21.4). Also compiles on 2.31 (redscript 0.5.31).

## Character Creator UI Improvements 1.1.0

- Paging: page number buttons between `<` and `>` (the current page in cyan; with many pages the first, the last and the ones around the current page, with "..." between) replace FIRST / ‹ › / LAST. The mouse wheel pages the grid.
- Search box in the grid's header: filters as you type by display or internal name, case-insensitive, favorites still first; "N of M options" while filtering; X clears it. While typing, the creator's own keys are held off.
- Controller support: A on a grid row opens its grid; in the grid the D-pad moves a focus (across pages at the edges), A applies, LB / RB page, Y favorites, B closes.
- Follows HUD Painter's colors (optional): the grid, buttons and row toggles use its active preset's MainColors; the game's own colors without it.

## Character Creator UI Improvements 1.0.0

First release. Developed as "Hair Grid", which was never published.

- A grid picker for 9 character-creator rows: hairstyle, mouth, nose, jaw, ears, cyberware, facial tattoos, piercings and eye makeup.
  - Each row gets a vanilla-style `◁ ▦ ▷` layout; the middle button opens a paged grid (3×9) of every entry, modded CCXL entries included.
  - Clicking a tile applies it immediately. The grid opens on the page with the current entry.
- Favorites: a footer star toggles the entry currently applied; favorites move to the front of their category with a gold star (only favorites show one, and clicking it unfavorites).
  - Stored by internal name per category and shared across saves (Codeware persistent service).
  - A fading notice confirms each add or remove.
- Paging: `< PREV` / `NEXT >`, plus `FIRST` / `LAST` (with `‹` / `›`) when a row has more than two pages.
- Minimize: a `[–]`/`[+]` toggle on every row, voice tone included, collapses rarely-changed rows to a single bare line. The choice is remembered across saves.
- Styled with the game's MainColors palette; long names are clipped to the tile.
- While a grid is open, Esc closes it, and confirm/randomize input is blocked.
