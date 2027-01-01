#!/usr/bin/env bash
# TEST ONLY. GRANTED=<id> start.sh <id> <package> [<2.5 folder of an earlier turn> [<2.31 folder of an earlier turn>]] : both launches of F56's last turn, once it is granted. First 2.5, short: the two faults of the
# review, and search and X as before. Then 2.31, only if 2.5 answered all of it (with the third argument: if it did in that folder, for the same package). With the fourth: only the typing frames, twice, and the nine checks; that folder's good answers stand for the rest. Comes back at once; log: dist/evidence/F56/turn<id>.log
set -u; HERE=$(dirname "$(readlink -f "$0")"); E=$(readlink -f "$HERE/../../..")/dist/evidence/F56; HUB=$HOME/nexus_mods_dev/bin; Q=${1:-}; Z=${2:-}; GO=; [ "${!#}" != go ] || GO=1
A=$E/q${Q}_25; OLD=; [ $# -lt 3 ] || [ "$3" = go ] || { OLD=1; A=$(readlink -m "$3"); }; B=$E/q${Q}_231; P=; [ $# -lt 4 ] || [ "$4" = go ] || P=$(readlink -m "$4"); FIRST="finish hair x pad_picker"; THEN="finish place hair x speed key_frames pad_picker"
if [ -z "$GO" ]; then no(){ echo "REFUSED: $*"; exit 1; }
 [ -n "$Q" ] && [ "${GRANTED:-}" = "$Q" ] || no "only after the turn is granted"
 "$HUB/game-queue" status | grep -q "^#$Q running" || no "$Q isn't the running turn"
 [ -f "$Z" ] && case $Z in *-"$(sha256sum "$Z" | cut -c1-8)".zip) ;; *) false;; esac || no "no package, or its name and number differ"
 { [ -n "$OLD" ] || [ ! -e "$A" ]; } && [ ! -e "$B" ] || no "this turn's folders exist already"
 [ -z "$OLD" ] || [ "$(cat "$A/package" 2>/dev/null)" = "$(sha256sum "$Z" | cut -d" " -f1)" ] || no "$A ran another package"
 [ -z "$P" ] || [ "$(cat "$P/package" 2>/dev/null)" = "$(sha256sum "$Z" | cut -d" " -f1)" ] || no "$P ran another package"
 setsid -f "$0" "$Q" "$Z" ${OLD:+"$A"} ${P:+"$P"} go >"$E/turn$Q.log" 2>&1 </dev/null; sleep 3; cat "$E/turn$Q.log"; exit; fi
export ZIP=$Z SHA=$(sha256sum "$Z" | cut -c1-8) HOLD=240; D=$(date +%Y%m%d)-f56-q$Q
[ -n "$OLD" ] || STEPS=$FIRST "$HERE/run.sh" "$A" copy25 "$E/harness" "$D-25"
if [ "$(cat "$A/done" 2>/dev/null)" = restored ] && python3 -B -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import launch; sys.exit(not launch.all_good(sys.argv[2], sys.argv[3:]))' "$HERE" "$A" $FIRST; then
 ASK=$THEN; [ -z "$P" ] || { ASK=key_frames; export PRIOR=$P TWICE=key_frames HOLD=0; }
 REPLAY=1 NAV_BODY=m STEPS=$ASK "$HERE/run.sh" "$B" copy231 "$E/harness231" "$D-231"; echo "TURN OVER: 2.31 ran"
else echo "TURN OVER: 2.5 didn't pass, 2.31 not started"; fi
"$HUB/quiet" --up "$Q"
