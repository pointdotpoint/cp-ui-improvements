#!/usr/bin/env bash
# TEST ONLY, started by rehearse.sh inside bwrap. Makes the world up, runs the real run.sh, checks what is left of it.
[ "${F56_SANDBOX:-}" = 1 ] && ! [ -e $HOME/.config ] && ! [ -e $HOME/.local/share/Steam/steamapps/common ] && [ "$(ls /mnt/ssd_1tb)" = mod_backups ] || { echo "refused: only inside rehearse.sh"; exit 9; }
set -u; WHICH=${WHICH:-copy25}; V=2.5; X=3918682500; [ $WHICH = copy25 ] || { V=2.31; X=3918684544; }; export WHICH; G="/mnt/ssd_1tb/Cyberpunk 2077 $V"; CET="$G/bin/x64/plugins/cyber_engine_tweaks"; P=$HOME/.local/share/Steam/steamapps/compatdata/$X/pfx/drive_c/users/steamuser
mkdir -p "$G"/{r6/{scripts/CPUIImprovements/CharacterCreator,logs,cache},red4ext/{plugins,logs},archive/pc/mod,engine/config,bin/x64/plugins/AdvancedCrashReporter/reports} "$CET/mods/AppearanceMenuMod" /tmp/w /tmp/bin \
 "$P/AppData/Local/CD Projekt Red/Cyberpunk 2077" "$P/Saved Games" $HOME/game-tools/direct-2.5 $HOME/cp-inventory-ui-improvements/tools/harness $HOME/nexus_mods_dev/state
echo 'public func CCUI_Version() -> String = "1.1.1"' >"$G/r6/scripts/CPUIImprovements/CharacterCreator/ModInfo.reds"; echo db >"$CET/mods/AppearanceMenuMod/db.sqlite3"; echo l >"$G/red4ext/logs/red4ext-1.log"; echo l >"$G/r6/logs/redscript_rCURRENT.log"; echo l >"$CET/gamelog.log"
[ $WHICH = copy25 ] || { mkdir -p "$G/r6/scripts/appearanceChangeUnlocker" "$CET/mods/AppearanceChangeUnlocker/presets"; cp /in/AppearanceChangeUnlocker.archive "$G/archive/pc/mod/"; echo a >"$G/r6/scripts/appearanceChangeUnlocker/a.reds"; echo p >"$CET/mods/AppearanceChangeUnlocker/presets/p.preset"; }
cp /in/UserSettings.json "$P/AppData/Local/CD Projekt Red/Cyberpunk 2077/"; cp "$F56/sandbox/vpad.py" $HOME/cp-inventory-ui-improvements/tools/harness/
for n in xdotool gamescopectl; do cp "$F56/sandbox/client.py" /tmp/bin/$n; chmod +x /tmp/bin/$n; done; sed -i 's|/usr/bin/xdotool-stub|/tmp/bin/xdotool|' $HOME/cp-inventory-ui-improvements/tools/harness/vpad.py
cat >$HOME/game-tools/direct-2.5/launch-2.5-copy.sh <<L
#!/usr/bin/env bash
echo :99 >"\$CC_OUT/display"; cd "$CET/mods/ccui_f56_probe" || exit 1; ls -d "$G"/archive/pc/mod/Appear* "$G"/r6/scripts/appear* "$CET"/mods/AppearanceChange* 2>/dev/null && echo "THE OLD UNLOCKER IS STILL THERE" >>/tmp/w/park.log; [ -z "${REFILL:-}" ] || { mkdir -p "$CET/mods/AppearanceChangeUnlocker"; echo new >"$CET/mods/AppearanceChangeUnlocker/new.txt"; }; echo changed >"$CET/mods/AppearanceMenuMod/db.sqlite3"
sleep ${SLOW:-0}; python3 "$F56/sandbox/world.py" & w=\$!; while ! [ -p /tmp/w/la ]; do sleep .1; done; luajit "$F56/sandbox/cet_stub.lua" 2>/tmp/w/lua.err & l=\$!; trap 'kill \$w \$l' TERM; wait \$w; kill \$l
L
chmod +x $HOME/game-tools/direct-2.5/*.sh
sum(){ (cd /mnt/ssd_1tb && find "Cyberpunk 2077 $V" $HOME/.local -type f ! -name '*.lock*' ! -name '*.log' -exec sha256sum {} + | sort -k2); }; sum >/tmp/before
export HOLD=${HOLD:-3} PATH=/tmp/bin:/usr/bin QID= F56_IDLE=${F56_IDLE:-2}
"$F56/run.sh" /out/run $WHICH "$HARNESS" rehearsal >/out/turn.log 2>&1 & T=$!
[ -n "${TERM_AT:-}" ] && { until grep -q " $TERM_AT " /out/run/answers.log 2>/dev/null || ! kill -0 $T 2>/dev/null; do sleep .3; done; kill -TERM $T; echo "TERM sent at $TERM_AT"; }
wait $T; sum >/tmp/after; diff /tmp/before /tmp/after >/out/left.diff && echo "game folder and settings: as before" || { echo "LEFT BEHIND"; cat /out/left.diff; }
cp /tmp/w/*.log /tmp/w/*.err /out/ 2>/dev/null; [ -s /tmp/w/lua.err ] && { echo "lua:"; cat /tmp/w/lua.err; }; grep ERROR /tmp/w/world.log; echo "done: $(cat /out/run/done 2>/dev/null)"; tail -1 /out/run/answers.log
