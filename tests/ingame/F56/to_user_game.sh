#!/usr/bin/env bash
# The package that passed F56's last turn into the user's own game (Steam, 2.51), and back out.
#   to_user_game.sh install <turn's 2.5 folder> <turn's 2.31 folder> <package> <new backup folder>
#   to_user_game.sh undo <backup folder>
# Installs only the very package both launches ran, only if every step start.sh asks there has its good answer and 1.1.2's nine checks passed,
# and only over eafad77a, the build the user tried. The game must be closed.
set -euo pipefail; HERE=$(dirname "$(readlink -f "$0")"); W=$(readlink -f "$HERE/../../.."); HUB=$HOME/nexus_mods_dev/bin; M=r6/scripts/CPUIImprovements
export CP2077_DIR="$HOME/.local/share/Steam/steamapps/common/Cyberpunk 2077"; G=$CP2077_DIR; OLD=/mnt/ssd_1tb/mod_backups/char-creator/F56/CharacterCreatorUIImprovements-1.3.0-dev-b76954f-eafad77a.zip
no(){ echo "NOT DONE: $*" >&2; exit 1; }
closed(){ "$HUB/game-lock" check || no "a game or a deploy is running"; }
same_as_zip(){ python3 - "$1" "$G" "$M" <<'P'
import pathlib, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); g = pathlib.Path(sys.argv[2]); want = {n: z.read(n) for n in z.namelist() if not n.endswith("/")}
have = {p.relative_to(g).as_posix(): p.read_bytes() for p in (g / sys.argv[3]).rglob("*") if p.is_file()}
sys.exit(have != want)
P
}
passed(){ # <launch folder> <steps>
 [ "$(cat "$1/package")" = "$(sha256sum "$Z" | cut -d' ' -f1)" ] || no "$1 ran another package"
 [ "$(cat "$1/done")" = restored ] || no "$1 didn't restore everything"
 python3 -B -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import launch; sys.exit(not launch.all_good(sys.argv[2], sys.argv[3:]))' "$HERE" "$1" $2 || no "$1 has an open or a bad answer"; }
undo(){ [ -d "$1/CPUIImprovements" ] || no "no backup in $1"
 "$HUB/game-lock" run --holder char-creator -- bash -c 'rm -rf "$2" && cp -a "$1" "$2"' _ "$1/CPUIImprovements" "$G/$M"; diff -r "$1/CPUIImprovements" "$G/$M" && echo "undone: the game holds what it held before"; }
case ${1:-} in
 install) A=$2; B=$3; Z=$4; K=$5; [ -f "$Z" ] || no "no package $Z"; [ ! -e "$K" ] || no "$K exists"; closed
  eval "$(grep -oE '(FIRST|THEN)="[a-z_ ]+"' "$HERE/start.sh")"; passed "$A" "$FIRST"; passed "$B" "$THEN"
  [ "$(grep -c '^PASS ' "$B/replay.txt")" = 9 ] && ! grep -qv '^PASS ' "$B/replay.txt" || no "the nine checks didn't all pass"
  same_as_zip "$OLD" || no "the game doesn't hold eafad77a, look first"
  mkdir -p "$K"; cp -a "$G/$M" "$K/"; diff -r "$G/$M" "$K/CPUIImprovements" || no "bad backup"
  "$W/scripts/deploy.sh" --zip "$Z" && same_as_zip "$Z" || { echo "install failed, undoing"; same_as_zip "$OLD" || undo "$K"; no "install failed"; }
  echo "installed, every file compared with the package. Undo: $0 undo $K";;
 undo) closed; undo "$2";;
 *) no "to_user_game.sh install <2.5 launch> <2.31 launch> <package> <backup> | undo <backup>";;
esac
