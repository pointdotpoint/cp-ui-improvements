#!/usr/bin/env bash
# TEST ONLY. F56's whole turn, once it is granted: install the package and the probe, one hidden launch, all answers, put everything back.
# The quiet sign ("bin/quiet --up") is its caller's job: start.sh gives it once the last launch is over, so no speed is measured beside other work.
#   ZIP=<package> SHA=<its sha256, first 8> setsid -f run.sh <new out folder> <steam|copy25|copy231> <harness folder> <stamp> > <log> 2>&1 < /dev/null
# Answers: <out>/answers.json as they come. To end it early: touch <out>/stop (or TERM this script); it still puts everything back.
# <out>/done is written last: "restored" or what is still open. The harness' sup.sh ends the game after SUP_MAX seconds at the latest.
set -u; HERE=$(dirname "$(readlink -f "$0")"); OUT=$(readlink -m "$1"); WHICH=$2; H=$(readlink -f "$3"); STAMP=$4; export ZIP SHA SUP_MAX=${SUP_MAX:-1800}
. "$H/env.sh" "$WHICH"; CET="$G/bin/x64/plugins/cyber_engine_tweaks/mods"; MOD="$CET/ccui_f56_probe"; REDS="$G/r6/scripts/ccui_f56_probe"
QUIT=quit; [ "$WHICH" != copy231 ] || { QUIT=quit231; export NO_HEADER=1 CLICK_HOLD=.4 GRIDBTN_NEED=.48; }      # what 1.2.0's launches on 2.31 needed
say(){ echo "$(date +%T) $*"; }
BOX=/mnt/ssd_1tb/mod_backups/char-creator/$STAMP/$WHICH/parked      # 2.31: the old Appearance Change Unlocker waits here, it has its own copy of the page
grep -q -- '-r 360' "$H/wrap.sh" || { say "wrap.sh: gamescope needs -r 360, or the frame times stop at its 60 Hz"; exit 2; }
grep -q 'r6/scripts/ccui_f56_probe bin/x64' "$H/turn.sh" || { say "turn.sh doesn't take the probe out again: make the harness with harness.sh"; exit 2; }
for f in "$ZIP" "$CET" "$CP2077_SETTINGS" "$HERE/cet/init.lua" "$HERE/reds/ccui_f56_probe.reds"; do [ -e "$f" ] || { say "missing: $f"; exit 2; }; done
[ -e "$OUT" ] && { say "$OUT exists"; exit 2; }; [ -e "$MOD" -o -e "$REDS" ] && { say "a probe is already installed"; exit 2; }
[ -z "${PRIOR:-}" ] || [ "$(cat "$PRIOR/package")" = "$(sha256sum "$ZIP" | cut -d" " -f1)" ] || { say "PRIOR was another package"; exit 2; }
mkdir -p "$OUT"; sha256sum "$ZIP" | cut -d" " -f1 >"$OUT/package"; SUP=
# The harness' own pictures are of the whole screen: only the list on the right stays, V goes.
tidy(){ rm -f "$OUT/m_checks.png"; for p in "$OUT"/*.png; do case ${p##*/} in [1-5]_*|live_*|\*.png) ;; *) magick "$p" -fill black -draw 'rectangle 0,0 %[fx:int(w*824/1280)],%[fx:h-1]' "$p" || rm -f "$p";; esac; done; }
back(){ trap - EXIT; trap '' TERM INT HUP; touch "$OUT/stop"; local open=
 [ -n "$SUP" ] && { for _ in $(seq 180); do [ -e "$OUT/ended" ] && break; sleep 1; done; say "game: $(cat "$OUT/ended" 2>/dev/null || echo 'NO END SEEN')"; }
 cp "$MOD/out.txt" "$OUT/probe.log" 2>/dev/null; tidy
 # the log starts a new file at 5 MB: this launch's lines may be in both
 grep -ah "CCUIImprovements" "${CET%/mods}"/gamelog.1.log "$GLOG" 2>/dev/null | awk -v t="[$(cat "$OUT/started" 2>/dev/null)" 'substr($0, 1, 20) >= t' >"$OUT/ccui.log"; say "log: $(grep -ao 'Improvements [0-9.]* ready\|no search bar.*' "$OUT/ccui.log" | sort -u | tr '\n' ';')"
 [ ! -e "$BOX/parked.json" ] || "$HUB/game-lock" run --holder char-creator -- python3 "$HERE/park.py" back "$BOX" || open="Appearance Change Unlocker isn't back: park.py back $BOX"
 "$H/turn.sh" after "$WHICH" "$STAMP" && "$H/putback.sh" "$WHICH" "$STAMP" || open="${open:+$open; }turn.sh after / putback.sh failed"
 [ -e "$MOD" -o -e "$REDS" ] && open="$open; the probe is still installed"; "$HUB/game-profile" status || open="$open; test profile still active"
 echo "${open:-restored}" | tee "$OUT/done"; }
trap back EXIT; trap 'say "told to stop"; exit 1' TERM INT HUP
fg(){ "$@" & wait $!; }       # so that TERM is heard at once
"$H/turn.sh" before "$WHICH" "$STAMP" || { say "install failed"; exit 1; }
"$HUB/game-lock" run --holder char-creator -- bash -c 'mkdir "$1" "$2" && cp "$3/cet/init.lua" "$1/" && cp "$3/reds/ccui_f56_probe.reds" "$2/"' _ "$MOD" "$REDS" "$HERE" || { say "probe not installed"; exit 1; }
[ "$WHICH" != copy231 ] || python3 "$HERE/setsize.py" "$CP2077_SETTINGS" "${CC_W}x$CC_H" || { say "Resolution not set"; exit 1; }
[ "$WHICH" != copy231 ] || "$HUB/game-lock" run --holder char-creator -- python3 "$HERE/park.py" out "$G" "$BOX" || { say "Appearance Change Unlocker not parked"; exit 1; }
setsid "$H/sup.sh" "$OUT" "$WHICH" & SUP=1
for _ in $(seq 120); do [ -s "$OUT/display" ] || [ -e "$OUT/ended" ] && break; sleep 1; done
# A start can stand for minutes while a plugin loads (165 s on the 2.31 copy, 3 of 5 starts on 28 Dec); run.py's own wait for the menu begins once the game runs scripts
t0=$SECONDS; while [ $((SECONDS - t0)) -lt 900 ] && [ ! -s "$MOD/out.txt" ] && [ ! -e "$OUT/ended" ] && [ ! -e "$OUT/stop" ]; do fg sleep 1; done; say "the game runs scripts after $((SECONDS - t0)) s"
fg python3 "$H/run.py" "$OUT" nav || { [ $QUIT = quit231 ] && grep -q "never saw the appearance list" "$OUT/run.log" && say "list not recognized in the picture: launch.py asks the probe whether it is there"; } || { say "didn't reach the appearance page"; exit 1; }
ask(){ fg ${LIM:+timeout "$LIM"} python3 "$HERE/launch.py" "$OUT" --mod "$MOD" --settings "$CP2077_SETTINGS" "$@"; rc=$?; say "launch.py rc=$rc"; }
# STEPS="q1 picker": only these. PRIOR=<out folder of an earlier launch of the same package>: its good answers stand for the rest.
a=(); [ -n "${STEPS:-}" ] && a+=(--only $STEPS); [ -n "${PRIOR:-}" ] && a+=(--prior "$PRIOR/answers.json"); ask "${a[@]}"
# TWICE="key_frames": measured once more right after it, both rounds have to be good
[ -z "${TWICE:-}" ] || [ -e "$OUT/ended" ] || grep -q "STOP" "$OUT/answers.log" || { cp "$OUT/answers.json" "$OUT/answers-round1.json"; ask --again --only $TWICE; }
# Not everything answered: the game stays up HOLD seconds, reruns included, so that a mistake in launch.py can be corrected and its steps asked
# again without another launch. The step names go into <out>/again (none = enough). A rerun that wouldn't be done in time doesn't begin.
py(){ python3 -B -I -c "import sys; sys.path.insert(0, sys.argv[1]); import launch; $1" "$HERE" "${@:2}"; }
[ -z "${STEPS:-}" ] || ! py 'sys.exit(not launch.all_good(sys.argv[2], sys.argv[3:]))' "$OUT" $STEPS || { rc=0; say "every step asked has its good answer"; }
! grep -q "STOP the bar" "$OUT/answers.log" || { rc=0; REPLAY=; say "no bar: nothing more to ask"; }
t0=$SECONDS; end=$((t0 + ${HOLD:-300})); [ $rc = 0 ] || say "WAITING ${HOLD:-300} s for $OUT/again"
while [ $rc != 0 ] && [ $SECONDS -lt $end ] && [ ! -e "$OUT/ended" ] && [ ! -e "$OUT/stop" ]; do
 py 'sys.exit(bool(launch.other_game(sys.argv[2])))' "$G" || { say "another game is open: no more waiting"; break; }
 [ -e "$OUT/again" ] || { fg sleep 1; continue; }
 read -r steps <"$OUT/again"; rm "$OUT/again"; [ -n "$steps" ] || break
 need=$(py 'print(launch.needs(sys.argv[2], sys.argv[3:]) or "")' "$OUT" $steps); left=$((end - SECONDS))
 if [ -z "$need" ]; then say "REFUSED $steps: no time known for them"; elif [ "$need" -gt $left ]; then say "REFUSED $steps: needs $need s, $left left"
 else say "again $steps: $need s of $left"; LIM=$left; ask --again --only $steps; fi; done
say "held $((SECONDS - t0)) s"
# REPLAY=1: with everything above answered, 1.1.2's nine Esc, paging and pick checks, each with its own line in <out>/replay.txt. NAV_BODY=m: the male body
if [ -n "${REPLAY:-}" ] && [ ! -e "$OUT/ended" ] && [ ! -e "$OUT/stop" ]; then fg python3 "$H/run.py" "$OUT" checks; say "replay rc=$?"
 for c in "Esc over a tile" "Esc over a page button" "Esc over the favorites button" "right click on a tile" "Esc twice while typing, pointer on the box" "Esc twice while typing, pointer on the tile" "pick 1" "pick 2" "pick 3"; do
  l=$(grep -E "^[0-9:]+ (PASS|FAIL) $c( |$)" "$OUT/run.log" | tail -1 | cut -d" " -f2-); echo "${l:-NOT ANSWERED $c}"; done | tee "$OUT/replay.txt"; fi
py 'print("log:", launch.fill(sys.argv[2], sys.argv[3]))' "$OUT" "$MOD"      # pushes the mod's lines out of the log's buffer
fg python3 "$H/run.py" "$OUT" $QUIT; say "quit rc=$?"
