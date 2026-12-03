#!/usr/bin/env bash
# Offline compile check against the installed game's vanilla script bundle, with the redscript-cli
# that matches it (RS_VER, see scripts/lib.sh: 0.5.32 for patch 2.5, 0.5.31 for 2.31).
#   scripts/check.sh          our sources + Codeware
#   scripts/check.sh --full   also every installed r6/scripts mod and RED4ext plugin scripts
#                             (catches conflicts with other mods hooking the same methods)
#   scripts/check.sh --log    show mod-related lines from the game's last redscript log
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib.sh"
GAME="${CP2077_DIR:-$HOME/.local/share/Steam/steamapps/common/Cyberpunk 2077}"
CLI="$ROOT/.tools/$(rs_dir "$RS_VER")/target/release/redscript-cli"
SRC="$ROOT/src/r6/scripts/CPUIImprovements"

if [[ "${1:-}" == "--log" ]]; then
    LOG="$GAME/r6/logs/redscript_rCURRENT.log"
    grep -nE "ERROR|WARN|CPUIImprovements|CCUIImprovements" "$LOG" || echo "no errors or mod lines in $LOG"
    exit 0
fi

rs_build "$ROOT/.tools" "$RS_VER"

OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT

args=(-s "$SRC" -s "$GAME/red4ext/plugins/Codeware/Scripts")
if [[ "${1:-}" == "--full" ]]; then
    # Every installed mod except the deployed copy of ours; ours comes from the source tree.
    args=(-s "$SRC")
    for entry in "$GAME"/r6/scripts/*; do
        [[ "$(basename "$entry")" == "CPUIImprovements" ]] && continue
        [[ -d "$entry" || "$entry" == *.reds ]] && args+=(-s "$entry")
    done
    for d in "$GAME"/red4ext/plugins/*/Scripts; do args+=(-s "$d"); done
fi

if [[ "${1:-}" != "--full" ]]; then
    if rs_compile "$CLI" "$OUT/log" "${args[@]}" -b "$GAME/r6/cache/final.redscripts" -o "$OUT/final.redscripts"; then
        grep -E "WARN|ERROR" "$OUT/log" || true
        echo "compile OK (redscript $RS_VER)"
        exit 0
    fi
    cat "$OUT/log"
    rs_hint "$OUT/log" || true
    echo "compile FAILED" >&2
    exit 1
fi

# Some installed mods fail offline (the game resolves extra script paths at launch),
# so only report diagnostics that point at our files.
rs_compile "$CLI" "$OUT/log" "${args[@]}" -b "$GAME/r6/cache/final.redscripts" -o "$OUT/final.redscripts" || true
# A compiler that can't read the bundle reports nothing about our files: that's not a pass.
if rs_hint "$OUT/log"; then
    echo "compile FAILED" >&2
    exit 1
fi
ours="$(grep -A4 -E "(ERROR|WARN).*CPUIImprovements" "$OUT/log" || true)"
others="$(grep -E "ERROR.*At " "$OUT/log" | grep -vc CPUIImprovements || true)"
if [[ -n "$ours" ]]; then
    echo "$ours"
    exit 1
fi
echo "no diagnostics in CPUIImprovements ($others errors from other mods ignored)"
