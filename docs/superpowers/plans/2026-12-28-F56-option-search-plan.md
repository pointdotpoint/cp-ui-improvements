# F56 plan: search bar above the options list

Spec: `docs/superpowers/specs/2026-12-28-F56-option-search-design.md` (approved, D569).

1. [x] Offline tests: `option_search_test.py` (matching, positions, rebuilt list, work per key), `search_keys_test.py` (keys, Esc,
   Enter, mouse, stolen focus, for the bar and the grids' box).
2. [x] `SearchFocus.reds`: the grids' focus handling, moved out of `OptionGridOverlay.reds` and used by both boxes.
3. [x] `OptionSearch.reds`: the bar, the matching, the menu hooks. `RowCollapse.reds` needs no change: it looks up children inside
   one row, and the list only right after the voice tone row was added.
4. [x] Read the files listed in the spec under "Still to check"; adjust the bar's place and look.
5. [x] Compile on 2.31, 2.5 and 2.51, then every test and `release-check.sh`.
6. [ ] Commit, dev package (copy kept), rehearsal, one launch: criteria 5 to 10 and the new-game half of 11.
7. [ ] Changelog, page text, test sheet (README is done).

## The launch

`tests/ingame/F56/`, test only, not in the package: `launch.py` (the steps; `RULES` are the pass criteria, fixed before the
build), `cet/` and `reds/` (the probe), `run.sh` (the whole turn: install, one hidden launch, put back), `harness.sh` (makes the harness copy it needs), `fake.py`
(stand-in game for `tests/f56_launch_test.py`), `sandbox/rehearse.sh` (the whole turn on a made-up game in bwrap). `KeyGuard.reds` answers the first question below either way;
if `q1_guard` says NO, the file and `CCUI_IsHeldBack` can go.

## What only the game can answer

- Does an event handled in `OnPreOnRelease` still reach the widget under the pointer? If so, Enter or F typed with the pointer
  on a row's ▷ steps the row, and those buttons need a check of their own.
- Does the mouse's press reach `Input/Key`? If not, every click while typing would count as a typed key and be held back.
- Does the scroll area follow the shorter slider and the shorter list by itself?
- Does the controller's D-pad skip hidden rows?
