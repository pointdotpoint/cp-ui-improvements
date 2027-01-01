#!/usr/bin/env bash
# TEST ONLY. try_install.sh <new out folder> <2.5 rehearsal or launch> <2.31 one> <package> : tries to_user_game.sh on a copy of the user's installed
# mod folder inside bwrap (their game folder is only read, to copy that one folder). A rehearsal's nine checks count as passed here.
set -eu; HERE=$(dirname "$(readlink -f "$0")"); W=$(readlink -f "$HERE/../../../.."); O=$(readlink -m "$1"); A=$(readlink -f "$2"); B=$(readlink -f "$3"); Z=$(readlink -m "$4"); G="$HOME/.local/share/Steam/steamapps/common/Cyberpunk 2077"
HUB=$HOME/nexus_mods_dev; R=/mnt/ssd_1tb/mod_backups/char-creator/F56/CharacterCreatorUIImprovements-1.3.0-dev-b76954f-eafad77a.zip
if [ "${F56_SANDBOX:-}" != 1 ]; then [ ! -e "$O" ]; mkdir -p "$O"; exec bwrap --unshare-all --die-with-parent --new-session --clearenv --setenv PATH /usr/bin --setenv HOME "$HOME" --setenv F56_SANDBOX 1 --setenv PYTHONDONTWRITEBYTECODE 1 \
 --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib /lib64 --proc /proc --dev /dev --tmpfs /tmp --tmpfs /home --tmpfs /mnt --ro-bind "$W/tests" "$W/tests" --ro-bind "$W/scripts" "$W/scripts" \
 --ro-bind "$HUB/bin" "$HUB/bin" --ro-bind "$HUB/mods.json" "$HUB/mods.json" --ro-bind "$A" "$A" --ro-bind "$B" "$B" --ro-bind "$Z" "$Z" --ro-bind "$R" "$R" --ro-bind "$G/r6/scripts/CPUIImprovements" /in \
 --bind "$O" /out --chdir /tmp bash "$HERE/try_install.sh" /out "$A" "$B" "$Z"; fi
[ ! -e "$G" ] && [ ! -e "$HOME/.config" ] || { echo refused; exit 9; }
T="$HERE/../to_user_game.sh"; I="$G/r6/scripts/CPUIImprovements"; mkdir -p "$G/r6/scripts" "$HUB/state"; cp -a /in "$I"; echo x >"$G/r6/scripts/other.reds"; n=0
tree(){ (cd "$G/r6/scripts" && find . -type f -exec sha256sum {} + | sort -k2 | sha256sum); }; was=$(tree)
ok(){ echo "PASS $1"; }; bad(){ echo "FAIL $1"; n=1; }
refuses(){ w=$1; shift; if "$T" install "$@" >/out/last 2>&1; then bad "$w: went ahead"; elif [ "$(tree)" = "$was" ]; then ok "refuses $w, nothing changed ($(tail -1 /out/last))"; else bad "$w: refused but changed the folder"; fi; }
cp -r "$A" /tmp/a; cp -r "$B" /tmp/b; sed -i 's/^NOT ANSWERED /PASS /' /tmp/b/replay.txt
cp -r /tmp/a /tmp/a1; python3 -c 'import json; p="/tmp/a1/answers.json"; a=json.load(open(p)); a["finish"]["answer"]="NO"; json.dump(a, open(p, "w"))'; refuses "a NO on 2.5" /tmp/a1 /tmp/b "$Z" /tmp/k
cp -r /tmp/b /tmp/b1; python3 -c 'import json; p="/tmp/b1/answers.json"; a=json.load(open(p)); a["pad_picker"]["answer"]="NOT ANSWERED"; json.dump(a, open(p, "w"))'; refuses "an open answer on 2.31" /tmp/a /tmp/b1 "$Z" /tmp/k
cp -r /tmp/b /tmp/b2; sed -i '4s/^PASS/FAIL/' /tmp/b2/replay.txt; refuses "a failed check of the nine" /tmp/a /tmp/b2 "$Z" /tmp/k
refuses "another package" /tmp/a /tmp/b "$R" /tmp/k
echo "// edited" >>"$I/CharacterCreator/ModInfo.reds"; w0=$was; was=$(tree); refuses "a changed installed mod" /tmp/a /tmp/b "$Z" /tmp/k; rm -r "$I"; cp -a /in "$I"; was=$w0
exec 8>"$G/.pmui-deploy.lock"; flock 8; refuses "a locked folder" /tmp/a /tmp/b "$Z" /tmp/k; flock -u 8
"$T" install /tmp/a /tmp/b "$Z" /tmp/k4 >/out/install.log 2>&1 && ok "installs" || { bad install; cat /out/install.log; }
python3 - "$Z" "$G" <<'P' && ok "the folder is the package, other mods untouched" || bad "folder differs from the package"
import pathlib, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); g = pathlib.Path(sys.argv[2]); have = {p.relative_to(g).as_posix(): p.read_bytes() for p in (g / "r6/scripts").rglob("*") if p.is_file()}
sys.exit(have != {n: z.read(n) for n in z.namelist()} | {"r6/scripts/other.reds": b"x\n"})
P
"$T" undo /tmp/k4 >/out/undo.log 2>&1 && [ "$(tree)" = "$was" ] && ok "undo: exactly as before, eafad77a" || { bad undo; cat /out/undo.log; }
[ $n = 0 ] && echo "RESULT: PASS" || echo "RESULT: FAIL"
