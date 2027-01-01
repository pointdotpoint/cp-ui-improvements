#!/usr/bin/env bash
# TEST ONLY. rehearse.sh <new out folder> <harness> <package> [WHICH=copy231] [FAULT=<fault of fake.py>] [TERM_AT=<answer>]
# The real run.sh, launch.py, cet/init.lua, harness, deploy.sh and hub tools on a made-up game in bwrap: no network, own process
# list, /home and /mnt made up (real folders it reads are read-only there; no Steam, no game, no prefix).
set -eu; HERE=$(dirname "$(readlink -f "$0")"); F=$(dirname "$HERE"); W=$(readlink -f "$F/../../.."); O=$(readlink -m "$1"); H=$(readlink -f "$2"); Z=$(readlink -m "$3"); shift 3
I=${F56_IN:-}; ZF=${I:+$I/package.zip}; ZF=${ZF:-$Z}      # F56_IN: checks.sh's copies, shown inside at the real places
[ ! -e "$O" ]; mkdir -p "$O" "$O.in"; X=3918682500; LB=(); case " $* " in *" WHICH=copy231 "*) X=3918684544; printf '#!/usr/bin/env bash\nexec $HOME/game-tools/direct-2.5/launch-2.5-copy.sh "$@"\n' >"$O.in/launcher"; chmod +x "$O.in/launcher"; LB=(--ro-bind "$O.in/launcher" "$H/launch-231-cc.sh");; esac
[ $X != 3918684544 ] || cp "/mnt/ssd_1tb/Cyberpunk 2077 2.31/archive/pc/mod/AppearanceChangeUnlocker.archive" "$O.in/"
U="$HOME/.local/share/Steam/steamapps/compatdata/$X/pfx/drive_c/users/steamuser/AppData/Local/CD Projekt Red/Cyberpunk 2077/UserSettings.json"; [ -z "$I" ] || [ $X = 3918684544 ] || U="$I/UserSettings.json"; cp "$U" "$O.in/"
E=$HOME/cp-ui-improvements/dist/evidence; EN=(); PB=(); for a in "$@"; do EN+=(--setenv "${a%%=*}" "${a#*=}"); case $a in PRIOR=*) PB+=(--ro-bind "${a#*=}" "${a#*=}");; esac; done
exec bwrap --unshare-all --die-with-parent --new-session --clearenv --setenv PATH /usr/bin --setenv HOME $HOME --setenv F56_SANDBOX 1 --setenv F56 "$F" --setenv HARNESS "$H" --setenv EV "$E" \
 --setenv ZIP "$Z" --setenv SHA "$(sha256sum "$ZF" | cut -c1-8)" --setenv PYTHONDONTWRITEBYTECODE 1 "${EN[@]}" \
 --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib /lib64 --ro-bind /etc/fonts /etc/fonts --ro-bind /etc/ImageMagick-7 /etc/ImageMagick-7 --proc /proc --dev /dev --tmpfs /tmp --tmpfs /home --tmpfs /mnt \
 --ro-bind "$F" "$F" --ro-bind "$W/scripts" "$W/scripts" --ro-bind "$H" "$H" --ro-bind "$E/g251-smoke" "$E/g251-smoke" --ro-bind "$ZF" "$Z" --ro-bind $HOME/nexus_mods_dev/bin $HOME/nexus_mods_dev/bin --ro-bind $HOME/nexus_mods_dev/mods.json $HOME/nexus_mods_dev/mods.json --ro-bind /etc/localtime /etc/localtime \
 "${PB[@]}" "${LB[@]}" --ro-bind "$O.in" /in --bind "$O" /out --chdir /tmp bash "$F/sandbox/inside.sh"
