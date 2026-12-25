# F40 plan: a grid on every Selector row (1.2.0)

Spec: `docs/superpowers/specs/2026-12-25-F40-grid-for-remaining-rows-design.md`. Branch `feature/F40-grid-all-rows`
from 2a6f25e (1.1.2). Worktree `~/.mod-worktrees/cp-ui-improvements-F40`.

1. **Test first:** `tests/grid_rows_test.py`, Python ports of `CCUI_GetsGrid`, `CCUI_MinGridEntries`, `CCUI_RowKey`,
   `CCUI_KeyIsFree`, `CCUI_FavoriteKey` and the three entry adapters, with 8 mutations that must be caught.
2. **Rules** in `GridTargets.reds`: remove `CCUI_IsGridSlot`; add the functions above, `CCUI_UsesColorPicker`,
   `CCUI_RowKeyOf`, `CCUI_KindName`; add the `gameuiAppearanceInfo.definitions` branch to the adapters.
3. **Glue:** `MenuHooks.reds` (`CreateEntry` uses the rule and the key guard and logs one debug line per row;
   `OnOptionUpdated`, `CCUI_OpenFor` match by row key), `OptionGridOverlay.reds` (`IsOpenFor`, favorite count),
   `OptionFavorites.reds` (comment and parameter name), `SelectorGallery.reds` (`CCUI_Select` appearance branch).
4. **Version and docs:** `CCUI_Version()` 1.2.0, changelog, README, Nexus description, test sheet rows 38-43.
5. **Offline:** all `tests/*.py`; `scripts/check.sh` on 2.51, 2.5 and 2.31; `scripts/release-check.sh`.
6. **Game** (spec, test plan): debug build on 2.51 for every row, then the release zip on 2.51, 2.5 and 2.31.
7. **After the game:** correct the row names in the changelog and description to what the log showed, fill the
   sheet, write `docs/releases/v1.2.0.md`, self-check against the quality bar, `REVIEW_READY`.
