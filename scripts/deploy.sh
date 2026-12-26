#!/usr/bin/env bash
# Copy the mod's scripts into the game. The game compiles them on next launch.
#   scripts/deploy.sh              install / update from the source tree
#   scripts/deploy.sh --zip FILE   install a packaged zip as a user would: remove the old folder,
#                                  extract, then check every installed file against the zip
#   scripts/deploy.sh --uninstall  remove
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME="${CP2077_DIR:-$HOME/.local/share/Steam/steamapps/common/Cyberpunk 2077}"
DEST="$GAME/r6/scripts/CPUIImprovements"

if [[ ! -d "$GAME/r6/scripts" ]]; then
    echo "game not found at $GAME (set CP2077_DIR)" >&2
    exit 1
fi

# Shared game deploy lock (same file as Photo Mode UI Improvements and the hub's game-lock).
# Held on fd 9 until the script exits, covering install, --zip and uninstall.
LOCK="$GAME/.pmui-deploy.lock"
exec 9>"$LOCK"
if ! flock -n 9; then
    echo "game folder locked by: $(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["owner"])' "$LOCK.owner" 2>/dev/null || echo unknown holder)" >&2
    exit 1
fi

rm -rf "$DEST"
if [[ "${1:-}" == "--uninstall" ]]; then
    echo "removed $DEST"
    exit 0
fi

if [[ "${1:-}" == "--zip" ]]; then
    ZIP="${2:?--zip needs a file}"
    [[ -f "$ZIP" ]] || { echo "no such zip: $ZIP" >&2; exit 1; }
    echo "zip: $ZIP"
    echo "sha256: $(sha256sum "$ZIP" | cut -d' ' -f1)"
    python3 - "$ZIP" "$GAME" "$DEST" <<'PY'
import hashlib, os, sys, zipfile
zip_path, game, dest = sys.argv[1:4]
prefix = "r6/scripts/CPUIImprovements/"
with zipfile.ZipFile(zip_path) as z:
    names = [n for n in z.namelist() if not n.endswith("/")]
    bad = [n for n in names if not n.startswith(prefix) or ".." in n.split("/")]
    if bad or not names:
        sys.exit(f"refusing zip: unexpected entries {bad or '(empty)'}")
    z.extractall(game, names)
    wrong = []
    for n in names:
        with open(os.path.join(game, n), "rb") as f:
            if hashlib.sha256(f.read()).digest() != hashlib.sha256(z.read(n)).digest():
                wrong.append(n)
installed = sorted(os.path.relpath(os.path.join(r, f), game).replace(os.sep, "/")
                   for r, _, fs in os.walk(dest) for f in fs)
extra = sorted(set(installed) - set(names))
missing = sorted(set(names) - set(installed))
if wrong or extra or missing:
    sys.exit(f"VERIFY FAILED: differ {wrong}, extra {extra}, missing {missing}")
print(f"verified: {len(names)} installed files match the zip, no extra files")
PY
    exit 0
fi

cp -r "$ROOT/src/r6/scripts/CPUIImprovements" "$DEST"
echo "installed to $DEST:"
find "$DEST" -name '*.reds' | sed "s|$GAME/||"
