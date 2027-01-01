#!/usr/bin/env bash
# TEST ONLY. harness.sh <new folder> : the 1.2.0 harness with what F56 needs changed.
set -e; S=/mnt/ssd_1tb/mod_backups/char-creator/releases/1.2.0/evidence/harness; D=$1; [ ! -e "$D" ]; mkdir -p "$(dirname "$D")"; cp -r "$S" "$D"; rm -rf "$D/old" "$D/__pycache__"
one(){ [ "$(grep -cF -- "$2" "$D/$1")" = 1 ] || { echo "$1: '$2' isn't there once"; exit 1; }; python3 - "$D/$1" "$2" "$3" <<'P'
import sys; p, a, b = sys.argv[1:]; t = open(p).read(); assert t.count(a) == 1; open(p, "w").write(t.replace(a, b))
P
}
one wrap.sh '--backend headless' '-r 360 --backend headless'
one turn.sh 'worktrees/cp-ui-improvements-F40' 'worktrees/cp-ui-improvements-F56'
one turn.sh "--holder char-creator -- \$M 'archive" "--holder char-creator -- \$M r6/scripts/ccui_f56_probe bin/x64/plugins/cyber_engine_tweaks/mods/ccui_f56_probe archive/pc/mod/AppearanceChangeUnlocker.archive r6/scripts/appearanceChangeUnlocker bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceChangeUnlocker 'archive"      # a second way back for what park.py moves
one turn.sh '"$HUB/game-lock" run --holder char-creator -- "$W/scripts/deploy.sh"' '"$W/scripts/deploy.sh"'     # takes the lock itself since 1.2.0
one run.py "not see.grid(f) and bool(see.find(f, 'custom'))" "not see.grid(f) and onlist(f)"      # 2.31's list has no header to be recognized by
one run.py "shutil.copy(s.pic[k], f)" "shutil.copy(s.pic[k], f); NO = os.environ.get('NO_HEADER') and k == 'rows'; NO and (lambda i: (i.paste((20, 20, 28), (985, 44, 1210, 84)), i.save(f, 'png')))(Image.open(f).convert('RGB'))"      # the rehearsal's list neither
one run.py "'body': [(795, 350, 'ident'), (470, 350, 'ident')]" "'body': [(795, 350, N), (470, 350, N)]"
one run.py "        t = {'menu': [(163, 327, 'start')" "        N = 'rows' if os.environ.get('NO_HEADER') else 'ident'
        t = {'menu': [(163, 327, 'start')"
one run.py "    if not p: shot('no_hairstyle_row')" "    if not p or p[1] > 535:      # further down the list, or its lower half with the grid button cut off (#1139: at 568): the search bar brings it up
        log('HAIRSTYLE is not on the screen, searching for it'); click(1000, 110); g.sleep(.6); g.type('hairstyle'); g.sleep(1); g.key('Escape'); g.sleep(.6); g.move(640, 60); g.sleep(.8); p = hairstyle()
    if not p: shot('no_hairstyle_row')"
one run.py "g.move(640, 60); g.sleep(.8); p = see.find(look(), 'hairstyle', need=.9)" "g.move(640, 60); g.sleep(.8); p = hairstyle()"
# 2.31 draws the word otherwise: 0.74 to 0.81 against 2.5's picture in #1138, 0.99 against its own; HAIR COLOR gets up to 0.83
one run.py 'def opengrid():' "def hairstyle(): f = look(); return see.find(f, 'hairstyle', need=.9) or see.find(f, 'hairstyle231', need=.9)
def opengrid():"
cp "$(dirname "$(readlink -f "$0")")/hairstyle231.png" /mnt/ssd_1tb/mod_backups/char-creator/F56/rehearse/low231.png "$D/t/"
# rehearsal with FAKE_FAR=1: HAIRSTYLE isn't on the screen until it is typed into the search bar. FAKE_LOW=1: #1139's page, where it is the last row and cut off
one run.py "        if b == 3: s.st = 'rows'" "        if (os.environ.get('FAKE_FAR') or os.environ.get('FAKE_LOW')) and s.st == 'rows' and near(1000, 110): s.st = 'bar'; return
        if b == 3: s.st = 'rows'"
one run.py "    def type(s, t): assert s.st == 'type1', s.st" "    def type(s, t):
        if s.st == 'bar': s.found = t == 'hairstyle'; return
        assert s.st == 'type1', s.st"
one run.py "            if os.environ.get('FAKE_OLD'):   # 1.1.1's two bugs" "            if s.st == 'bar': s.st = 'rows'; return
            if os.environ.get('FAKE_OLD'):   # 1.1.1's two bugs"
one run.py "NO = os.environ.get('NO_HEADER') and k == 'rows';" "FAR = os.environ.get('FAKE_FAR') and k == 'rows' and not getattr(s, 'found', 0); FAR and (lambda i: (i.paste((60, 30, 36), (855, 440, 960, 472)), i.save(f, 'png')))(Image.open(f).convert('RGB')); NO = os.environ.get('NO_HEADER') and k == 'rows'; LOW = os.environ.get('FAKE_LOW') and k == 'rows' and not getattr(s, 'found', 0); LOW and (shutil.copy(see.T / 'low231.png', f), setattr(s, 'low', 1)); NO = NO and not LOW;"
one env.sh 'CC_W=2560 CC_H=1440' 'CC_W=2560 CC_H=1440 CC_SCALE=2'     # the size 1.2.0's launch used on 2.31; in a small window that copy draws 1152x720 with bars (#1046)
# the game must draw the size the scripts count in: another size ends the launch at the first picture, black bars after four in a row (a film can have them)
cp "$(dirname "$(readlink -f "$0")")/picsize.py" "$D/"
one run.py "        if s.K != 1: Image.open(f)" "        if not getattr(s, 'sized', 0):
            v = picsize.check(Image.open(f), (int(os.environ.get('CC_W', 1280)), int(os.environ.get('CC_H', 720)))); s.wrong = getattr(s, 'wrong', 0) + 1 if v else 0
            if v == '': s.sized = 1; log('picture size as wanted')
            if v and (s.wrong >= 4 or 'between' not in v): raise Stop('WRONG SIZE: ' + v)
        if s.K != 1: Image.open(f)"
one run.py "import see" "import see, picsize"
chmod +x "$D"/*.sh; echo "$D"
