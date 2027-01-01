#!/usr/bin/env python3
"""TEST ONLY. F56's one launch: every open question gets YES, NO or NOT ANSWERED from the log.

  launch.py <out> --mod <game>/bin/x64/plugins/cyber_engine_tweaks/mods/ccui_f56_probe --settings <UserSettings.json>

Starts on the appearance page of a new game (the harness' `run.py nav` goes there, `run.py quit` ends the
game). RULES below are the pass criteria, fixed on 2026-12-28 before the build; picker, refresh, click_ms and key_frames were
changed on the same day for launch 3 only, on the lead's word and before it (launch 2 keeps its verdict). A step that goes wrong is
written down and the next one starts from a clean list, so one launch answers everything. Answers go to
<out>/answers.json after every step. Pictures hold the right-hand list only; V is never in one.
fake.py runs all this against a stand-in game (tests/f56_launch_test.py).
"""
import itertools, json, os, pathlib, random, re, statistics, subprocess, sys, time

IDLE_S = float(os.environ.get("F56_IDLE", 10))      # one stretch with or without the bar (shorter in the sandbox only)
PAIRS, FLOOR_MS = 6, 0.05
KEY_MS, CLICK_MS, FRAME_MS, FRAME_MID_MS = 1.0, 1.0, 4.0, 1.0
TRIES, CLICKS, QUIET_S = 12, 12, float(os.environ.get("F56_QUIET", 2))
LIST = (825, 36, 1205, 655)     # what a picture shows, of 1280x720
UNIT = 720 / 2160               # the game gives places in pixels of the screen, but sizes in 4K units (found in launch 1)
CLEAR = 10.5                    # units of clear edge around the visible line in the picture a row's frame is
VPAD = str(pathlib.Path.home() / "cp-inventory-ui-improvements/tools/harness/vpad.py")

RULES = {
 "place": "The bar is visible, above the first row, and in the picture its left and right line are at most 1 pixel (of 1280) beside the first row's.",
 "look": "In the picture, with nobody using it: the bar's line is as bright as the rows' lines and its fill as the arrow cells' (red, green and blue at most 25 of 255 apart).",
 "hair": "'hair' typed on the keyboard: exactly the rows with hair in their name stay, and the list is at its top.",
 "accents": "'háïr' in the bar shows the same rows as 'hair'.",
 "x": "A mouse click on the X in the bar, while typing and after leaving it: the bar is empty and every row is back.",
 "erase": "End and one Backspace per letter, on the keyboard, empty the bar and bring every row back, each time a step starts.",
 "q1": "QUESTION 1. F, then Enter, typed with the pointer on a row's right arrow: every row's value is the same before and after, the F is in the bar, Enter leaves the bar.",
 "q1_guard": "QUESTION 1, for our own knowledge: does the game still tell a button of a key that was already held back? YES = KeyGuard.reds is needed, NO = it can go.",
 "finish": "REVIEW 1. F, then Enter, typed in the bar with the pointer on NEXT (the game's own word: it is lit): the F is in the bar, Enter leaves it, the page isn't finished.",
 "pad_picker": "REVIEW 2. While the bar is in use, the controller's A on a color row's button: the picker opens, Esc closes it, V's preview has its input back and Q turns V.",
 "letters": "'qwerfad' typed with the pointer on a right arrow (and on RANDOMIZE, if this page has it): all 7 letters in the bar, no value changed, V not turned.",
 "q2_row": "QUESTION 2. A click on a row's right arrow while typing: the bar is left, that row steps, the text stays.",
 "q2_empty": "QUESTION 2. A click on empty space while typing: the bar is left, and Q turns V again (it didn't while typing).",
 "q2_minimize": "QUESTION 2. A click on a row's minimize box, twice while typing and twice not: the bar is left and the row is minimized, and another click brings it back.",
 "q3_1": "QUESTION 3. A word that leaves 1 row: exactly that row shows, at the first row's place, not more than 2 units left or right of where rows are.",
 "q3_3": "QUESTION 3. The same with 3 rows, and none overlaps the next.",
 "q3_4": "QUESTION 3. The same with 4 rows, and none overlaps the next.",
 "nothing": "A word no row has: no row shows and the 'No matches' line does.",
 "grid": "On a filtered list: a row's grid opens, and Esc closes it with the filter kept.",
 "grid_qe": "GRID CHANGE 1. Q and E typed in the grid's box: both letters are in it and V doesn't turn.",
 "grid_enter": "GRID CHANGE 2. Enter with the pointer on the grid's box: the box is left and the grid stays open.",
 "picker": f"On a filtered list, {TRIES} clicks on a color row's color picker button, half of them while typing, each with its record: it opens each time, the bar is gone while it is open and back after Esc. A click that reached the button and didn't open it is a NO, whoever caused it. A click that never reached the button proves nothing, but then the answer can't be YES either.",
 "picker_guard": f"For our own knowledge, only if a click failed: {TRIES} more in the same launch without KeyGuard's wrap on that button. YES = without the wrap it opens each time, so the wrap keeps it shut.",
 "esc": "Esc while typing leaves the bar, keeps the text and asks nothing; the next Esc asks whether to leave the creator.",
 "refresh": "R (randomize) with 'hair' in the bar, after leaving it: values change, the same rows show as before, each the same option, and they are exactly the rows with hair in their name. Hidden rows may hold another option afterwards only if the same press with an empty bar swaps options too (up to 3 presses, same launch). What changed is written down.",
 "q4": "QUESTION 4. The controller's D-pad, pressed 6 times on a filtered list: the highlight moves and is never on a hidden row.",
 "key_ms": f"Script for one key: at most {KEY_MS} ms on average over 400 text changes that hide or show most rows.",
 "click_ms": f"The mod's own handler for a real mouse click into the bar: median of {CLICKS} clicks at most {CLICK_MS} ms, AND its work on the list with nothing remembered from an earlier click, as on the first one, at most {CLICK_MS} ms on average over 100. The very first click of the launch is reported by itself, with what ran in it.",
 "key_frames": f"Typing for real, in turns with quiet, within a minute or so, at least 100 frames of each: the median frame with a key at most {FRAME_MID_MS} ms longer than the median one without, and the 99th percentile at most {FRAME_MS} ms longer. The longest of each kind and every frame over 20 ms with a key are reported.",
 "idle_calls": "With the bar on screen and nobody using it, none of the search's script runs.",
 "idle_frames": f"Frame time without a frame limit, {PAIRS} pairs of stretches, bar off and bar on, in random order within a pair: median of the 'on' medians minus median of the 'off' medians is at most {FLOOR_MS} ms, or at most the usual difference between two 'off' stretches (the median over all their pairs) if that is larger; in that second case the answer is NO COST FOUND, with how fine the measurement was, and not YES. Both numbers are reported whatever the answer.",
}
INFO = {"q1_guard", "picker_guard"}     # answered, but neither answer is a fault
GOOD = ("YES", "NO COST FOUND")

def other_game(own, proc="/proc"):
    """a game running that isn't the hidden test copy in the folder `own`: the virtual controller would act there too"""
    exe, mine = "Cyberpunk" + "2077.exe", "/".join(pathlib.Path(own).parts[-2:]).lower() + "/"
    if "/steamapps/common/" in str(own) + "/": return "the hidden game is the user's own install, theirs couldn't be told apart"
    for d in pathlib.Path(proc).iterdir():
        if not d.name.isdigit(): continue
        try: a = (d / "cmdline").read_bytes().split(b"\0", 1)[0].decode(errors="replace")
        except OSError: continue
        if exe in a and mine not in a.replace("\\", "/").lower(): return f"another game is open (process {d.name})"

class Stop(Exception): pass         # the game is gone
class Miss(Exception): pass         # this step can't be answered

def busy(own, proc="/proc", names=5):
    """What ran beside the game since the last call: {"others": cores, "game": cores, "top": "name 0.50, ..."}. From the computer's own clock, so short-lived programs count too"""
    global SEEN
    tick, now, t = os.sysconf("SC_CLK_TCK"), {}, time.time(); mine = re.sub(r"[\\/]+", "/", str(own)).lower(); cpu = list(map(int, (pathlib.Path(proc) / "stat").read_text().split("\n")[0].split()[1:9]))
    for d in pathlib.Path(proc).iterdir():
        if not d.name.isdigit(): continue
        try: s = (d / "stat").read_text(); a = (d / "cmdline").read_bytes().replace(b"\0", b" ").decode(errors="replace")
        except OSError: continue
        name = s[s.index("(") + 1:s.rindex(")")]; f = s[s.rindex(")") + 2:].split(); path_ = re.sub(r"[\\/]+", "/", a).lower()
        now[d.name] = (name, int(f[11]) + int(f[12]), name == "gamescope" or name.startswith("gamescope") or mine.split("/")[-1] in path_ and ".exe" in path_)
    was, SEEN = SEEN, (t, sum(cpu) - cpu[3] - cpu[4], now)
    if not was: return None
    sec = max(t - was[0], .01) * tick; use = {p: (n, (c - was[2].get(p, (n, 0, 0))[1]) / sec, g) for p, (n, c, g) in now.items()}
    game = sum(u for _, u, g in use.values() if g); top = sorted(((u, n) for n, u, g in use.values() if not g), reverse=True)[:names]
    return {"others": round(max((SEEN[1] - was[1]) / sec - game, 0), 2), "game": round(game, 2), "top": ", ".join(f"{n} {u:.2f}" for u, n in top)}
SEEN = None

def gpu():
    """programs that use the graphics card at this moment, in percent; "" when nvidia-smi can't say"""
    try: o = subprocess.run(["nvidia-smi", "pmon", "-c", "1", "-s", "u"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.SubprocessError): return ""
    r = [l.split() for l in o.splitlines() if not l.startswith("#")]; return ", ".join(f"{x[-1]} {x[3]}%" for x in r if len(x) > 4 and x[3].isdigit() and int(x[3]) > 0)

def path(p, q):
    """the pointer's way from p to q, as events (kind, x, y, pause). The game works with the last event but one (kb/lessons.md, launch 2's pictures):
    without the step aside and back at the end it still has the pointer a tenth of the way behind when the click comes"""
    way = [("to", round(p[0] + (q[0] - p[0]) * i / 10), round(p[1] + (q[1] - p[1]) * i / 10), .02) for i in range(1, 11)]
    return way[:-1] + [("to", *q, .08), ("by", 1, 0, .08), ("by", -1, 0, .25)]

def slant(x, y):
    """the page is drawn a little turned: how far a point of the list is above its flat place (measured in launch 1's pictures)"""
    return 1 + (360 - y) * .0211 * (x - 851) / 304 if x > 825 else 0

def look(png, bar, frame):
    from PIL import Image
    im = Image.open(png).convert("RGB"); mid = statistics.median
    def line(x, y0, y1):
        """the brightest upright line within 7 pixels of x: its place and color"""
        hits = []
        for y in range(round(y0), round(y1)):
            Y = round(y - slant(x, y)) - LIST[1]; c = max(range(round(x) - 7, round(x) + 8), key=lambda u: im.getpixel((u - LIST[0], Y))[0]); hits.append((c, im.getpixel((c - LIST[0], Y))))
        at = mid(h[0] for h in hits); near = [h[1] for h in hits if abs(h[0] - at) <= 1]
        return at, tuple(round(mid(c[i] for c in near)) for i in range(3))
    def fill(x, y):
        Y = round(y - slant(x, y)) - LIST[1]; p = [im.getpixel((round(x) - LIST[0] + dx, Y + dy)) for dx in range(-3, 4) for dy in range(-3, 4)]; return tuple(round(mid(c[i] for c in p)) for i in range(3))
    h, k, c = bar[3] - bar[1], frame[3] - frame[1], CLEAR * UNIT
    side = Image.new("RGB", (330, 78)); side.paste(im.crop((20, round(bar[1]) - LIST[1] - 9, 350, round(bar[3]) - LIST[1] + 3)), (0, 0))
    side.paste(im.crop((20, round(frame[3]) - LIST[1] - 33, 350, round(frame[3]) - LIST[1] + 3)), (0, 42))
    if isinstance(png, pathlib.Path): side.resize((1320, 312), 0).save(png.with_name(png.stem + "_side.png"))        # the bar over a row's arrow cells, for a person's eye
    b0, b1 = line(bar[0], bar[1] + .25 * h, bar[1] + .85 * h), line(bar[2], bar[1] + .2 * h, bar[1] + .6 * h)
    r0, r1 = line(frame[0] + c, frame[1] + .65 * k, frame[1] + .85 * k), line(frame[2] - c, frame[1] + .1 * k, frame[1] + .55 * k)
    return dict(left=(b0[0], r0[0]), right=(b1[0], r1[0]), line=(b1[1], r1[1]), fill=(fill((bar[0] + bar[2]) / 2 + 30, bar[1] + h / 2), fill(frame[0] + .28 * (frame[2] - frame[0]), frame[1] + .78 * k)))

# A game drawn K times as big (CC_SCALE=2: 2560x1440, the 2.31 copy) is driven and seen as 1280x720. Only these three know K, and with K = 1 they change nothing.
def to_game(K, kind, x, y): return (x * K, y * K) if kind == "to" else (x, y)       # the step aside and back stays one pixel, as in run.py
def from_game(K, cmd, a):
    """the probe's answer. Only "where" is touched, and of it only the place: the size comes in 4K units, whatever the screen. "at" goes through aim(), which measures its factor"""
    if K == 1 or not cmd.startswith("where ") or not re.fullmatch(r"-?[\d.]+( -?[\d.]+){3}", a): return a
    x, y, w, h = a.split(); return f"{float(x) / K} {float(y) / K} {w} {h}"
def shrink(K, im): return im if K == 1 else im.reduce(K)        # the average of K x K pixels

class Real:
    def __init__(s, out, mod, settings):
        s.K = int(os.environ.get("CC_SCALE", 1))
        s.out, s.mod, s.settings, s.n, s.p = out, pathlib.Path(mod), settings, 0, (640, 60)
        s.env = dict(os.environ, DISPLAY=(out / "display").read_text().strip())
        if (out / "wayland").exists(): s.env["GAMESCOPE_WAYLAND_DISPLAY"] = (out / "wayland").read_text().strip()
        s.vpad = None
    def alive(s):
        if (s.out / "ended").exists(): raise Stop("the game ended: " + (s.out / "ended").read_text().strip())
    def ask(s, cmd, secs=20):
        s.n += 1; me = f"c{os.getpid()}_{s.n}"; tmp = s.mod / "cmd.tmp"; tmp.write_text(f"{me} {cmd}\n"); tmp.rename(s.mod / "cmd.txt")
        for _ in range(int(secs / .05)):
            time.sleep(.05); s.alive()
            f = s.mod / "out.txt"
            lines = [l[len(me) + 1:] for l in f.read_text(errors="replace").splitlines() if l.startswith(me + " ")] if f.exists() else []
            if lines and lines[-1] == "end": return from_game(s.K, cmd, "\n".join(lines[:-1]))
        raise Miss(f"the probe didn't answer '{cmd}'")
    def xd(s, *a): s.alive(); subprocess.run(["xdotool", *map(str, a)], env=s.env, check=True)
    def sleep(s, t): time.sleep(t)
    def move(s, x, y):
        for kind, X, Y, pause in path(s.p, (x, y)): s.xd(*(["mousemove"] if kind == "to" else ["mousemove_relative", "--"]), *to_game(s.K, kind, X, Y)); time.sleep(pause)
        s.p = (x, y)
    def button(s): s.xd("mousedown", 1); time.sleep(.1); s.xd("mouseup", 1); time.sleep(.35)
    def key(s, k, held=.08): s.xd("keydown", k); time.sleep(held); s.xd("keyup", k); time.sleep(.3)
    def type(s, t): s.xd("type", "--delay", 110, t); time.sleep(.4)
    def picture(s, name):
        from PIL import Image
        raw = s.out / "_raw.png"; raw.unlink(missing_ok=True); s.alive()
        try:
            subprocess.run(["gamescopectl", "screenshot", str(raw)], env=s.env, capture_output=True)
            for _ in range(20):
                time.sleep(.3)
                if raw.exists() and raw.stat().st_size: time.sleep(.4); break
            else: return
            im = Image.open(raw).convert("RGB")
            if s.K != 1: im.crop([v * s.K for v in LIST]).save(s.out / f"{name}_raw.png")       # the list as the game drew it, for a doubtful one-pixel line
            shrink(s.K, im).crop(LIST).save(s.out / f"{name}.png"); return True
        finally: raw.unlink(missing_ok=True)        # it has V in it
    def look(s, name, bar, frame):
        """from the picture: where the bar's and the first row's outer lines are, their color, and both fills"""
        return look(s.out / f"{name}.png", bar, frame)
    def limits(s):
        found = {}
        def walk(x):
            if isinstance(x, dict):
                if x.get("name") in ("VSync", "MaximumFPS_OnOff"): found[x["name"]] = x.get("value")
                for v in x.values(): walk(v)
            elif isinstance(x, list):
                for v in x: walk(v)
        walk(json.loads(pathlib.Path(s.settings).read_text(encoding="utf-8-sig"))); return found
    def pad(s, cmds):
        """refuses, and takes the controller out, while any other game is open; asked before it is made and before every press"""
        def alone():
            why = other_game(s.mod.parents[5])
            if why: s.close(); raise Miss(f"no virtual controller: {why}")
        alone()
        if not s.vpad:
            s.vpad = subprocess.Popen([sys.executable, "-I", VPAD], env=dict(os.environ, HARNESS_RUN=str(s.out / "vpad")), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(4)
            if s.vpad.poll() is not None or not (s.out / "vpad/cmd").exists(): s.vpad = None; raise Miss("the virtual controller didn't start")
            alone()
        fd = os.open(s.out / "vpad/cmd", os.O_WRONLY | os.O_NONBLOCK); os.write(fd, (cmds + "\n").encode()); os.close(fd); time.sleep(.6)
    def close(s):
        if s.vpad: s.vpad.terminate(); s.vpad.wait(5); s.vpad = None; return True

class Run:
    def __init__(s, g, out):
        s.own = [*pathlib.Path(getattr(g, "mod", "-")).parents][:6][-1]      # the game's folder, six above the probe's
        s.g, s.out, s.answers, s.erased, s.unerased = g, out, {}, 0, []; s.scale, s.off, s.first = None, [0, 0], None
    def log(s, *a):
        line = time.strftime("%T ") + " ".join(map(str, a)); print(line, flush=True)
        with (s.out / "answers.log").open("a") as f: f.write(line + "\n")
    def ans(s, k, ok, note, say=None):
        s.answers[k] = {"answer": say or ("NOT ANSWERED" if ok is None else "YES" if ok else "NO"), "rule": RULES[k], "seen": note}
        (s.out / "answers.json").write_text(json.dumps(s.answers, indent=1)); s.log(s.answers[k]["answer"], k, "|", note)
    # ---- reading
    def ask(s, cmd, **k):
        a = s.g.ask(cmd, **k)
        if "ERROR" in a: raise Miss(f"{cmd}: {a}")
        return a
    def state(s): return dict(p.split("=", 1) for p in s.ask("state").strip().split(";"))
    def on(s, key): return s.state()[key] == "true"
    def rows(s):
        k = ("i", "name", "kind", "value", "visible", "hint", "arrow", "grid", "small", "over")
        r = [dict(zip(k, l.split(";"))) for l in s.ask("rows").splitlines()]
        for x in r:
            x["i"] = int(x["i"])
            for b in ("visible", "hint", "arrow", "grid", "small"): x[b] = x[b] == "true"
        return r
    def shown(s): return [r for r in s.rows() if r["visible"]]
    def values(s): return [(r["name"], r["value"]) for r in s.rows()]
    def counts(s):
        a = s.ask("counts").split(" ", 1); return {k: int(v) for k, v in (p.split("=") for p in a[1].split(";") if p)} if len(a) > 1 and a[1] else {}
    def where(s, what, i=0):
        a = s.ask(f"where {what} {i}")
        if a == "none": raise Miss(f"no {what} on row {i}")
        x, y, w, h = map(float, a.split()); return [x, y, x + w * UNIT, y + h * UNIT]      # in pixels of the screen
    # ---- acting
    def aim(s):
        """how the game counts the pointer's place, and how far it is off from where the driver sends it"""
        s.scale, s.off, p = None, [0, 0], []
        for y in (200, 500):
            s.g.move(640, y); p.append(s.ask("at").split())
        moves, d = int(p[1][0]) - int(p[0][0]), (float(p[1][2]) - float(p[0][2])) / 300
        s.scale = min((1, 1.5, 2, 3), key=lambda k: abs(k - d)); near = moves > 0 and abs(s.scale - d) < .05
        if near: s.off = [float(p[1][1]) / s.scale - 640, float(p[1][2]) / s.scale - 500]
        else: s.scale = None
        s.log("the game's pointer:", f"{d:.3f} of its units a pixel, off by {s.off[0]:.0f}, {s.off[1]:.0f}" if near else f"not reported in a way the driver understands ({p}): only the widgets tell")
    def at(s): a = s.ask("at").split(); return [float(a[1]) / s.scale, float(a[2]) / s.scale]
    def point(s, x, y):
        """the GAME's pointer to x, y: its own report is read back, and what is missing is made up for"""
        if s.scale and max(map(abs, s.off)) > 60:
            # It grows with every closed picker, until the driver's own pointer would have to leave the screen. In the corner the game's
            # pointer stops at the edge and the driver's comes after it.
            c = [1278 if s.off[0] > 0 else 1, 718 if s.off[1] > 0 else 1]; s.g.move(*c); a = s.at(); was = s.off; s.off = [a[0] - c[0], a[1] - c[1]]
            s.log(f"pointer {was[0]:.0f}, {was[1]:.0f} off, after the corner {s.off[0]:.0f}, {s.off[1]:.0f}")
        for _ in range(5):
            s.g.move(*(min(max(round(v - o), 1), m) for v, o, m in zip((x, y), s.off, (1278, 718))))
            if not s.scale: return
            a = s.at(); e = [a[0] - x, a[1] - y]
            if max(map(abs, e)) <= 1.5: return
            if max(map(abs, e)) > 5: s.log(f"the game had the pointer {e[0]:.0f}, {e[1]:.0f} off, corrected")
            s.off = [s.off[0] + e[0], s.off[1] + e[1]]
    def told(s, what, i):
        """the game's own word for what the pointer is on"""
        own = {"bar": "barhovered", "gridbox": "gridhovered", "clear": "clearhovered", "finish": "nexthovered"}
        if what in own: return s.on(own[what])
        r = s.rows()[i]
        if what in ("color", "toggle"): return r["over"] == what
        if what in ("next", "prev", "grid", "row"): return r[{"next": "arrow", "prev": "arrow", "grid": "grid", "row": "hint"}[what]]
        return None         # randomize: nothing tells; its place does
    def over(s, what, i=0):
        """aim(), and if the game's report of its pointer leads nowhere, once more by trying, as in launch 2"""
        try: return s.onto(what, i)
        except Miss as e:
            if not s.scale: raise
            was = s.scale, s.off; s.scale, s.off = None, [0, 0]
            try: s.onto(what, i)
            except Miss: s.scale, s.off = was; raise e       # trying doesn't find it either: a window is in the way, the report isn't to blame
            s.log(f"{e}; from here on without the pointer's report")
    def onto(s, what, i):
        """the pointer onto a widget. No click without the game's word that it is there: the widget is lit, and it wasn't before (a color
        button stays lit after its window closed), or else the game's pointer is inside its edges"""
        stale = bool(s.told(what, i))
        if stale: s.away(); stale = bool(s.told(what, i))
        a = s.where(what, i); s.where_x = a; cx, cy = (a[0] + a[2]) / 2, (a[1] + a[3]) / 2; wide = () if s.scale else [(x, y) for y in (0, 10, -10, 20, -20, 28, -28) for x in (0, 20, -20)]
        for dx, dy in ((0, 0), (0, -3), (0, 3), (0, -7), (0, 7), (-10, 0), (10, 0), *wide):
            if not (0 < cx + dx < 1280 and 0 < cy + dy < 720): continue
            s.point(cx + dx, cy + dy); lit = s.told(what, i)
            if lit and not stale:
                if not s.scale: s.off = [s.off[0] - dx, s.off[1] - dy]       # found by trying: the next aim starts from here
                return
            if s.scale and (lit or lit is None): p = s.at(); inside = a[0] <= p[0] <= a[2] and a[1] <= p[1] <= a[3]
            else: inside = False
            if inside: return
        if what in ("color", "toggle") and s.scale:         # no launch has shown these two light up: then the pointer's place has to do
            s.point(cx, cy); p = s.at()
            if a[0] <= p[0] <= a[2] and a[1] <= p[1] <= a[3]: s.log(f"{what} {i} doesn't light up; the game's pointer is inside it"); return
        raise Miss(f"the game never has the pointer on {what} {i} at {cx:.0f},{cy:.0f}" + (f", but at {[round(v) for v in s.at()]}" if s.scale else ""))
    def away(s): s.point(640, 60)
    def click(s, what, i=0): s.over(what, i); s.g.button()
    def enter(s):
        if not s.on("typing"): s.click("bar")
        if not s.on("typing"): raise Miss("a click on the bar doesn't start typing")
    def press(s, k, held=.08):
        """keys that would leave the creator (F, Enter) only go out while a box is in use"""
        if k in ("f", "Return"):
            t = s.state()
            if "true" not in (t["typing"], t["gridtyping"]): raise Miss(f"not typing, {k} not pressed")
        s.g.key(k, held)
    def text(s, word):
        """this word in the bar, typed on the keyboard, and the bar still in use"""
        s.empty(); s.enter()
        if word:
            s.g.type(word)
            if s.state()["text"].lower() != word: raise Miss(f"typed {word}, the bar has '{s.state()['text']}'")
    def empty(s):
        """with real keys, never with the X. If they fail, "erase" says so and the probe empties it: that must not cost the other steps their answer"""
        t = s.state()["text"]
        if not t: return
        s.enter(); s.g.key("End")
        for _ in t: s.g.key("BackSpace", .05)
        left, back = s.state()["text"], len(s.shown()); s.erased += 1
        if left or back != s.count: s.unerased.append(f"'{t}' -> '{left}', {back} of {s.count} rows")
        if left: s.ask("empty"); s.enter()
        if s.state()["text"]: raise Miss("not even the probe can empty the bar")
    def leave(s):
        if s.on("typing"): s.g.key("Escape"); s.g.sleep(.5)
        t = s.state()
        if t["question"] == "true": s.g.key("Escape"); s.g.sleep(1)     # a fault, and the step "esc" says so
        if t["typing"] == "true": raise Miss("Esc doesn't leave the bar")
    def clean(s):
        """back to the full list, whatever the last step left behind"""
        s.away()
        for _ in range(4):
            t = s.state()
            if "true" not in (t["gridtyping"], t["grid"], t["picker"], t["question"]): break
            s.g.key("Escape"); s.g.sleep(1)
        else: raise Miss("a window stays open")
        s.empty(); s.leave(); s.away()
    # ---- words
    def learn(s):
        s.names = s.ask("names").splitlines(); s.count = len(s.rows()); s.rest = s.where("row", 0)
        if len(s.names) != s.count: raise Stop(f"{len(s.names)} names for {s.count} rows")
        s.words = sorted({n[a:a + k] for n in s.names for k in range(1, 9) for a in range(len(n) - k + 1) if re.fullmatch("[a-z]+", n[a:a + k])}, key=lambda w: (len(w), w))
    def match(s, w): return [i for i, n in enumerate(s.names) if w in n]
    def word_for(s, n):
        w = [w for w in s.words if len(w) > 2 and len(s.match(w)) == n]
        if not w: raise Miss(f"no word leaves exactly {n} rows here")
        return w[0]
    def hit(s, text): return [i for i, n in enumerate(s.names) if all(w in n for w in text.split())]
    def f_words(s):
        """'facial ' first (from launch 2's list): with and without an f after it the same rows show, so nothing moves under the pointer"""
        seen = set()
        for w in ["facial ", *(w[:-1] for w in s.words if len(w) > 1 and w[-1] == "f"), *(w + " " for w in s.words if len(w) > 2)]:      # with a space before the f, and without one
            r, q = s.hit(w), s.hit(w + "f")
            if q and r[0] == q[0] and r[0] not in seen and s.all[r[0]]["kind"] in ("grid", "plain", "color") and not s.all[r[0]]["small"]: seen.add(r[0]); yield w, r[0]
    # ---- the steps
    def place(s):
        t = s.state(); b, r, f = s.where("bar"), s.where("row", 0), s.where("frame", 0); s.g.picture("1_rest")
        v = s.g.look("1_rest", b, f); far = lambda p: max(abs(m - n) for m, n in zip(*p)); d = [v[k][0] - v[k][1] for k in ("left", "right")]
        s.ans("place", t["barvisible"] == "true" and b[3] <= r[1] and max(map(abs, d)) <= 1, f"lines in the picture, bar and row: left {v['left']}, right {v['right']}; the bar's lower edge {b[3]:.1f}, the first row's upper {r[1]:.1f}")
        s.ans("look", far(v["line"]) <= 25 and far(v["fill"]) <= 25, f"line of the bar and of the row {v['line']}, fill of the bar and of the arrow cell {v['fill']}")
    def hair(s):
        s.text("hair"); r = [x["i"] for x in s.shown()]; t = s.state(); want = s.match("hair"); s.g.picture("2_hair")
        s.ans("hair", r == want and len(want) > 0 and float(t["scroll"]) == 0, f"rows {r}, wanted {want}, scroll {t['scroll']}")
    def accents(s):
        s.text("hair"); a = [x["i"] for x in s.shown()]; s.ask("set háïr"); b = [x["i"] for x in s.shown()]; s.ask("empty"); s.ans("accents", a == b and len(a) > 0, f"hair {a}, háïr {b}")
    def x(s):
        ok, notes = True, []
        for how in ("while typing", "after Esc"):
            s.text("hair")
            if how == "after Esc": s.leave()
            s.away(); stale = s.on("clearhovered")       # the X's color says whether the pointer is on it
            try: s.over("clear"); on = "on the X" if not stale else "(its color doesn't tell)"
            except Miss: on = "NEVER ON THE X"
            s.g.picture("2_x_" + how[-3:].strip()); s.g.button(); s.g.sleep(.3); t = s.state(); back = len(s.shown()); ok &= not t["text"] and back == s.count
            notes.append(f"{how}: pointer {s.g.p} {on}, X at {[round(v) for v in s.where_x]}, text then '{t['text']}', {back} of {s.count} rows")
        s.ans("x", ok, "; ".join(notes))
    def q1(s):
        for first, i in itertools.islice(s.f_words(), 6):        # the first such row whose arrow does step on a mouse click
            try: s.text(first); s.press("f"); s.leave(); was = s.values(); s.click("next", i)
            except Miss as e: s.log("q1:", e); s.clean(); continue
            if s.values() != was: break
        else: raise Miss("no row that keeps its place when an f is typed has an arrow that steps")
        s.text(first); s.over("next", i); before = s.values(); s.counts()
        s.press("f"); a, t = s.values(), s.state(); s.press("Return"); b, u = s.values(), s.state(); c = s.counts()
        s.leave(); s.over("next", i); s.g.button(); control = s.values() != b and s.counts().get("button", 0) > 0
        if not control: raise Miss("the same arrow doesn't step on a mouse click either, so the test shows nothing")
        s.ans("q1", before == a == b and t["text"].lower() == first + "f" and t["typing"] == "true" and u["typing"] == "false",
              f"{before[i]} -> F {a[i]} -> Enter {b[i]}, text '{t['text']}', typing after F {t['typing']}, after Enter {u['typing']}; others same: {before == b}")
        s.ans("q1_guard", c.get("handled", 0) > 0, f"handled events that reached a button: {c.get('handled', 0)}")
    def finish(s):
        s.text("hair"); s.over("finish"); s.counts(); seen = []
        for k in ("f", "Return"):
            on = s.on("nexthovered"); s.press(k); s.g.sleep(1); c = s.counts()
            if c.get("finished") or "ready=true" not in s.g.ask("ready"):
                s.ans("finish", False, f"{k} finished the page: {c}"); raise Stop("the page is finished, nothing more to ask")
            t = s.state(); seen.append((on, c.get("next", 0), t["text"].lower(), t["typing"], t["question"]))
        s.ans("finish", [x[2:] for x in seen] == [("hairf", "true", "false"), ("hairf", "false", "false")] if all(x[0] for x in seen) else None,
              "; ".join(f"{k}: NEXT lit {x[0]}, clicks the page heard of {x[1]}, text {x[2]}, typing {x[3]}, question {x[4]}" for k, x in zip(("F", "Enter"), seen)) + "; finished: no")
    def letters(s):
        notes, ok = [], True; i = next(r["i"] for r in s.all if r["kind"] in ("grid", "plain"))
        for what in ["next"] + (["randomize"] if s.on("randomize") else []):
            s.text(""); s.over(what, i); before, yaw = s.values(), s.state()["yaw"]; s.counts(); s.g.type("qwerfad"); s.g.sleep(1)
            t = s.state(); same = s.values() == before; turned = s.counts().get("rotate", 0); ok &= t["text"] == "QWERFAD" or t["text"] == "qwerfad"
            ok &= same and not turned and t["yaw"] == yaw; notes.append(f"on {what}: text {t['text']}, values same {same}, turns {turned}, yaw {yaw} -> {t['yaw']}")
        s.ans("letters", bool(ok), "; ".join(notes))
    def erase(s):
        s.text("eye col"); s.empty(); n = s.erased; s.ans("erase", n > 0 and not s.unerased, f"{n} times, left something: {s.unerased or 'never'}")
    def spin(s):
        s.counts(); y = s.state()["yaw"]; s.g.key("q", .4); return s.counts().get("rotate", 0) > 0 or s.state()["yaw"] != y
    def q2_row(s):
        s.text("hair"); r = next((r for r in s.shown() if r["kind"] in ("grid", "color")), None)
        if not r: raise Miss("no hair row with arrows")
        s.click("next", r["i"]); t, new = s.state(), s.rows()[r["i"]]["value"]
        s.ans("q2_row", t["typing"] == "false" and new != r["value"] and t["text"].lower() == "hair", f"typing {t['typing']}, {r['name']} {r['value']} -> {new}, text {t['text']}")
    def q2_empty(s):
        s.text(""); s.away(); during = s.spin(); s.text(""); s.away(); s.g.button(); t = s.state(); after = s.spin()
        s.ans("q2_empty", t["typing"] == "false" and t["previewoff"] == "false" and not during and after, f"typing {t['typing']}, Q turns V while typing {during}, after the click {after}")
    def q2_minimize(s):
        s.text("hair"); i = s.shown()[0]["i"]; ok, notes = True, []
        for typing in (True, False, True, False):
            if typing: s.enter()
            else: s.leave()
            s.click("toggle", i); t, small = s.state(), s.rows()[i]["small"]
            if small: s.click("toggle", i)
            back = not s.rows()[i]["small"]; ok &= t["typing"] == "false" and small and back
            notes.append(f"{'typing' if typing else 'not typing'}: minimized {small}, typing after it {t['typing']}, and back {back}")
        s.ans("q2_minimize", ok, "; ".join(notes))
    def few(s, n):
        w = s.word_for(n); s.text(w); s.away(); r = [x["i"] for x in s.shown()]; at = [s.where("row", i) for i in r]; s.g.picture(f"3_rows_{n}")
        side = max((abs(a[0] - s.rest[0]) for a in at), default=0); apart = all(a[3] <= b[1] + 1 for a, b in zip(at, at[1:]))
        s.ans(f"q3_{n}", r == s.match(w) and bool(at) and side <= 2 and abs(at[0][1] - s.rest[1]) <= 2 and apart,
              f"'{w}': rows {r}, wanted {s.match(w)}, sideways {side:.1f}, first row's top {at[0][1] if at else None} (at rest {s.rest[1]}), no overlap {apart}")
    def q3_1(s): s.few(1)
    def q3_3(s): s.few(3)
    def q3_4(s): s.few(4)
    def nothing(s):
        s.text("qqzz"); t = s.state(); n = len(s.shown()); s.g.picture("4_none"); s.ans("nothing", n == 0 and t["nomatch"] == "true", f"{n} rows, line {t['nomatch']}")
    def grid(s):
        s.text("hair"); r = next((r for r in s.shown() if r["kind"] == "grid"), None)
        if not r: raise Miss("no hair row with a grid")
        s.click("grid", r["i"]); s.g.sleep(1.5)
        if not s.on("grid"): s.ans("grid", False, "the grid doesn't open"); return
        s.click("gridbox")
        if not s.on("gridtyping"): raise Miss("a click on the grid's box doesn't start typing")
        s.counts(); s.press("q", .4); s.press("e", .4); t, turned = s.state(), s.counts().get("rotate", 0)
        s.ans("grid_qe", bool(re.fullmatch("q+e+", t["gridtext"].lower())) and not turned, f"text {t['gridtext']}, turns {turned}")
        s.over("gridbox"); s.press("Return"); t = s.state(); s.g.picture("5_grid")
        s.ans("grid_enter", t["gridtyping"] == "false" and t["grid"] == "true", f"typing {t['gridtyping']}, grid open {t['grid']}")
        s.away(); s.g.key("Escape"); s.g.sleep(1)
        if t["gridtyping"] == "true": s.g.key("Escape"); s.g.sleep(1)
        u = s.state(); s.ans("grid", u["grid"] == "false" and u["question"] == "false" and [x["i"] for x in s.shown()] == s.match("hair"), f"grid open {u['grid']}, question {u['question']}, text {u['text']}")
    def until(s, key, want, secs):
        for _ in range(int(secs / .25)):
            if s.state()[key] == want: return True
            s.g.sleep(.2)
        return s.state()[key] == want
    def picker(s):
        s.text("hair"); r = next((r for r in s.shown() if r["kind"] == "color"), None); tries = []
        if not r: raise Miss("no hair row with a color picker")
        def series(guard):
            got = []
            if not guard and s.ask(f"guard off {r['i']}") != "guard=true": raise Miss("the probe can't switch the wrap")
            for typing in [y for _ in range(TRIES // 2) for y in random.sample((True, False), 2)]:
                if typing: s.enter()
                else: s.leave()
                s.over("color", r["i"]); s.ask("notes"); s.g.button(); opened = s.until("picker", "true", 1.5); t = s.state(); u = t
                if opened:
                    s.g.sleep(1.5)          # Esc does nothing while the window still slides in
                    if guard and not got: s.g.picture("5_picker")
                    s.g.key("Escape"); s.until("picker", "false", 2); s.g.sleep(.5); u = s.state()
                n = s.ask("notes"); closed = not opened or (t["barvisible"], u["picker"], u["barvisible"], u["question"]) == ("false", "false", "true", "false")
                reached = "button:" in n or "lastkey true" in n         # the second: the wrap may have held it back before the probe's own note
                got.append((opened, reached, closed)); s.log(f"picker {len(got)}{'' if guard else ' without the wrap'}, {'typing' if typing else 'not typing'}: opened {opened}, reached the button {reached}, bar and Esc right {closed} [{n}]")
                if u["question"] == "true": s.g.key("Escape"); s.g.sleep(1)
            return got
        told = lambda l: f"opened {sum(x[0] for x in l)} of {len(l)}, reached the button {sum(x[1] for x in l)}, bar and Esc wrong {sum(not x[2] for x in l)}"
        on = series(True); shut = [x for x in on if not x[0]]; no = any(x[1] for x in shut) or not all(x[2] for x in on)
        s.ans("picker", False if no else None if shut else True, told(on) + "; each click is in answers.log")
        if not shut: s.ans("picker_guard", False, "not asked: it opened every time with the wrap on"); return
        try: off = series(False)
        finally: s.ask(f"guard on {r['i']}")
        s.ans("picker_guard", all(x[0] for x in off), f"without the wrap: {told(off)}; " + ("ONLY with the wrap on it fails: KeyGuard" if all(x[0] for x in off) else "it fails without the wrap too: not KeyGuard alone"))
    def esc(s):
        s.text("hair"); s.away(); s.g.key("Escape"); s.g.sleep(.7); a = s.state(); s.g.key("Escape"); s.g.sleep(1); b = s.state()
        if b["question"] == "true": s.g.key("Escape"); s.g.sleep(1)
        s.ans("esc", (a["typing"], a["question"], a["text"].lower(), b["question"]) == ("false", "false", "hair", "true"), f"first: typing {a['typing']}, question {a['question']}, text {a['text']}; second: question {b['question']}")
    def shuffle(s):
        """R, and which rows then hold another option"""
        s.away(); a = s.rows(); s.g.key("r"); s.g.sleep(6); b = s.rows()
        if [r["value"] for r in a] == [r["value"] for r in b]: raise Miss("R changed nothing, so the test shows nothing")
        return a, b, [f"{x['i']} {x['name']} -> {y['name']}" for x, y in zip(a, b) if x["name"] != y["name"]]
    def refresh(s):
        control = []
        for _ in range(3):          # the control: the bar is empty
            s.text(""); s.leave(); control.append(s.shuffle()[2])
            if control[-1]: break
        s.learn(); s.text("hair"); s.leave(); a, b, moved = s.shuffle(); show = lambda l: [(r["i"], r["name"]) for r in l if r["visible"]]
        s.names = s.ask("names").splitlines(); right = [i for i, _ in show(b)] == s.match("hair"); s.all = b; same = show(a) == show(b); s.ask("empty")
        s.ans("refresh", same and right and (not moved or any(control)), f"shown rows the same: {same}, and the right ones: {right}; rows that hold another option now: {moved or 'none'}; the same press with an empty bar: {control}")
    def unplug(s):
        """the controller only stays for its own step. The game then opens a window ("controller disconnected"); Enter closes it"""
        if not s.g.close(): return
        s.g.sleep(1.5)
        try: s.over("bar")
        except Miss:
            s.g.key("Return"); s.g.sleep(1.5)
            try: s.over("bar")
            except Miss as e: s.log("after the controller:", e)
    def pad_picker(s):
        s.text("hair"); r = next((r for r in s.shown() if r["kind"] == "color"), None); opened = False
        if not r: raise Miss("no hair row with a color picker")
        s.over("color", r["i"]); s.ask("notes")
        try:
            for how in ("tap A", "dpad down", "dpad up", "tap A"):         # A where the mouse is; if that does nothing, where the D-pad puts it
                if how == "dpad down" and not s.on("typing"): s.enter(); s.over("color", r["i"])        # the A before was a click beside the bar, which leaves it
                t = s.state()
                if (t["typing"], t["previewoff"]) != ("true", "true"): raise Miss(f"before {how} the bar isn't in use any more: typing {t['typing']}, V's input off {t['previewoff']}")
                s.g.pad(how); s.log("controller:", how)
                if how == "tap A" and s.until("picker", "true", 1.5): opened = True; break
            n = s.ask("notes")
            if not opened: raise Miss(f"the controller's A opens no color picker here [{n}]")
            s.g.sleep(1.5); s.g.picture("5_pad"); s.g.key("Escape"); closed = s.until("picker", "false", 2); s.g.sleep(.7); u = s.state(); turns = s.spin()
            s.ans("pad_picker", closed and turns and (u["previewoff"], u["barvisible"], u["question"], u["text"].lower()) == ("false", "true", "false", "hair"),
                  f"opened by {how}, closed {closed}; then V's input off {u['previewoff']}, Q turns V {turns}, typing {u['typing']}, bar {u['barvisible']}, question {u['question']} [{n}]")
        finally: s.unplug()
    def presses(s, seen):
        for n in range(6):
            s.g.pad("dpad down" if n < 4 else "dpad up"); r = s.rows(); seen.append(sorted((x["i"], x["visible"]) for x in r if x["hint"]))
    def q4(s):
        s.text("hair" if len(s.match("hair")) > 2 else s.word_for(3)); s.leave(); s.over("row", s.shown()[0]["i"]); seen = []
        try: s.presses(seen)
        finally: s.unplug()
        on = {i for x in seen for i, _ in x}
        if len(on) < 2: raise Miss(f"the virtual controller moves nothing here ({seen}): on the user's hand list")
        s.ans("q4", all(v for x in seen for _, v in x), f"highlighted (row, shown): {seen}")
    def one_click(s):
        """a real mouse click into the bar, and the time of the mod's own handler for it"""
        s.leave(); s.over("bar"); s.ask("click start"); s.g.button(); a = s.ask("click")
        if not s.on("typing"): raise Miss("a click on the bar doesn't start typing")
        if a == "none": return None
        ms, ran = re.fullmatch(r"ms=(\S+) ran=(\S*)", a).groups(); return float(ms), ran
    def speed(s):
        s.leave(); s.away(); k = float(s.ask("time keys 400", secs=60).split("=")[1]); s.ans("key_ms", k <= KEY_MS, f"{k:.4f} ms")
        p = {w: float(s.ask(f"time {w} 100", secs=60).split("=")[1]) for w in ("fresh", "clicks", "read", "lower", "fold", "filter")}
        parts = (f"the list's part when nothing is remembered, as on the first click, {p['fresh']:.3f} on average over 100, and when the rows are as before {p['clicks']:.3f}; "
                 f"names {p['read']:.3f}, lower case {p['lower']:.3f}, accents {p['fold']:.3f}, comparing {p['filter']:.3f}")
        c = [s.one_click() for _ in range(CLICKS)]; f = s.first
        if None in c: s.ans("click_ms", p["fresh"] <= CLICK_MS, f"the clicks' own handler wasn't seen {c.count(None)} times, so launch 2's way decides: {parts}"); return
        ms = [m for m, _ in c]; mid = statistics.median(ms); s.ans("click_ms", mid <= CLICK_MS and p["fresh"] <= CLICK_MS, f"median of {len(ms)} clicks {mid:.3f} ms ({min(ms):.3f} to {max(ms):.3f}); the very first " + (f"{f[0]:.3f}, ran {f[1]}, the later ones {c[-1][1]}" if f else "not measured")
              + "; " + parts)
    def stats(s):
        out = {"long": []}
        for l in s.ask("frames stop", secs=60).splitlines():
            name, rest = l.split(" ", 1)
            if name == "long": out["long"].append(rest)
            else: out[name] = {a: float(b) for a, b in (x.split("=") for x in rest.split())}
        return out
    def key_frames(s):
        s.text(""); s.away(); card = gpu(); busy(s.own); s.ask("frames start")
        def quiet(): s.g.sleep(.4); s.ask("frames quiet"); s.g.sleep(QUIET_S); s.ask("frames typing")
        s.ask("frames typing"); began = time.time()
        for _ in range(5):          # typing and quiet in turns, the quiet half with few rows and half with all of them, as typing has them
            s.g.type("hair color"); quiet()
            for _ in range(10): s.g.key("BackSpace", .05)
            quiet()
        took, f = time.time() - began, s.stats(); b = busy(s.own); s.log("load beside the game while typing:", json.dumps(dict(b or {}, graphics=[card, gpu()]))); k, q = f["keys"], f["quiet"]
        if min(k["n"], q["n"]) < 100: raise Miss(f"only {k['n']:.0f} frames with a key and {q['n']:.0f} without were seen; all frames median {f['all']['median']:.3f}, 99 of 100 under {f['all']['p99']:.3f}")
        mid, top = k["median"] - q["median"], k["p99"] - q["p99"]; late = f["after"]
        s.ans("key_frames", mid <= FRAME_MID_MS and top <= FRAME_MS, f"with a key / without: median {k['median']:.3f} / {q['median']:.3f} ({mid:+.3f}), 99 of 100 under {k['p99']:.3f} / {q['p99']:.3f} ({top:+.3f}), longest {k['max']:.3f} / {q['max']:.3f}; "
              f"{k['n']:.0f} and {q['n']:.0f} frames in {took:.0f} s; later than 3 frames after a key: median {late.get('median', 0):.3f}, 99 of 100 under {late.get('p99', 0):.3f}; over 20 ms with a key: {s.explain(f['long'])}")
    def explain(s, long):
        out = []
        for l in long:
            m = re.fullmatch(r"(\S+) frame=(\d) ran=(\S*) text=(.*)", l); now = m[4].lower(); full = "hair color"; rows = s.hit(now); was = [len(s.hit(x)) for x in (now[:-1], full[:len(now) + 1])]
            out.append(f"{m[1]} ms, frame {m[2]} of the key, ran {m[3]}, text '{now}', {len(rows)} rows show (a letter less: {was[0]}, a letter more: {was[1]})")
        return "; ".join(out) or "none"
    def idle(s):
        s.counts(); s.text("ha"); s.leave(); worked = s.counts().get("own", 0) > 0     # the counter does count when the bar is used
        s.text(""); s.leave(); s.away(); s.g.sleep(1); s.counts()
        order = [on for _ in range(PAIRS) for on in random.sample((False, True), 2)]; med, own, ticks, at = {False: [], True: []}, 0, 0, True; top = {False: [], True: []}
        for on in order:
            if on != at: s.ask("bar " + ("on" if on else "off")); at = on
            s.g.sleep(1.5); s.counts(); s.ask("frames start"); s.g.sleep(IDLE_S); f = s.stats()["all"]; med[on].append(f["median"]); top[on].append(f["max"]); c = s.counts(); ticks += c.get("gridtick", 0); own += c.get("own", 0) if on else 0
        if not at: s.ask("bar on")
        timer = f"the grid box's timer, as before F56: {ticks / (len(order) * IDLE_S):.0f} calls a second, at most {float(s.ask('time ticks 20000', secs=60).split('=')[1]) * 1000:.2f} us each with the counter"
        if worked: s.ans("idle_calls", own == 0, f"{own} calls in {PAIRS * IDLE_S:.0f} s with the bar on screen ({timer})")
        else: s.ans("idle_calls", None, "the counter doesn't count typing either, so its 0 shows nothing")
        mid = statistics.median; cost = mid(med[True]) - mid(med[False]); gaps = [abs(a - b) for a, b in itertools.combinations(med[False], 2)]; lim = s.g.limits()
        free = str(lim.get("VSync")).endswith("-Off") and lim.get("MaximumFPS_OnOff") is False; show = lambda on: " ".join(f"{m:.4f}" for m in med[on])
        ok, coarse = cost <= max(FLOOR_MS, mid(gaps)), mid(gaps) > FLOOR_MS
        s.ans("idle_frames", ok if free else None, (f"no cost found, measured no finer than {mid(gaps):.4f} ms: " if free and ok and coarse else "") + f"the bar costs {cost:+.4f} ms a frame of {mid(med[False]):.4f}; two 'off' stretches differ by {mid(gaps):.4f} usually, {max(gaps):.4f} at most; "
              f"off {show(False)}; on {show(True)}; longest frame off {max(top[False]):.1f}, on {max(top[True]):.1f}; order {''.join('+' if o else '-' for o in order)}; limits {lim}", "NO COST FOUND" if free and ok and coarse else None)
    # What launch 2 left open comes first, but the picker after every step with a small target: closing it moves the game's pointer, and no
    # launch has shown yet that the driver gets it back. The controller last: unplugging it opens a window.
    # "finish" before all others: if a key finishes the page, there is nothing left to ask.
    STEPS = [("finish", ["finish"]), ("q1", ["q1", "q1_guard"]), ("q2_minimize", ["q2_minimize"]), ("speed", ["key_ms", "click_ms"]), ("key_frames", ["key_frames"]), ("refresh", ["refresh"]),
             ("place", ["place", "look"]), ("hair", ["hair"]), ("accents", ["accents"]), ("x", ["x"]), ("letters", ["letters"]), ("q2_row", ["q2_row"]), ("q2_empty", ["q2_empty"]),
             ("q3_1", ["q3_1"]), ("q3_3", ["q3_3"]), ("q3_4", ["q3_4"]), ("nothing", ["nothing"]), ("grid", ["grid", "grid_qe", "grid_enter"]), ("esc", ["esc"]),
             ("erase", ["erase"]), ("idle", ["idle_calls", "idle_frames"]), ("picker", ["picker", "picker_guard"]), ("pad_picker", ["pad_picker"]), ("q4", ["q4"])]
    def keys_of(s, steps): return {k for n, ks in s.STEPS if n in steps for k in ks}
    def go(s, only=(), prior=None, again=False):
        """only: just these steps. prior: answers of an earlier launch of the same package, whose good ones stand for the steps not asked.
        again: these steps once more in the same running game, the other answers stay"""
        f = s.out / "answers.json"; asked = s.keys_of(only or [n for n, _ in s.STEPS]); times = s.out / "times.json"; took = json.loads(times.read_text()) if times.exists() else {}
        if again: s.answers = {k: v for k, v in json.loads(f.read_text()).items() if k not in asked}; s.log("again:", *only)
        elif prior: s.answers = {k: dict(v, seen="(earlier launch) " + v["seen"]) for k, v in json.loads(pathlib.Path(prior).read_text()).items() if k not in asked and v["answer"] in GOOD}
        (s.out / "rules.txt").write_text("\n".join(f"{k}: {v}" for k, v in RULES.items()) + "\n"); began = time.time()
        try:
            for _ in range(20):
                if "ready=true" in s.g.ask("ready"): break
                s.g.sleep(1)
            else: raise Stop("the bar or the probe isn't there")
            s.g.sleep(2); s.aim(); first = s.out / "first.json"
            try:
                if not again and {"speed", "key_frames"} & set(only or ["speed"]): s.first = s.one_click(); s.first and first.write_text(json.dumps(s.first)); s.log("the very first click:", s.first); s.leave()      # before anything else reads the rows
                elif first.exists(): s.first = json.loads(first.read_text())
            except Miss as e: s.log("the first click:", e)
            s.away(); s.learn(); s.all = s.rows(); s.log(s.count, "rows:", ", ".join(f"{r['i']} {r['name']} ({r['kind']})" for r in s.all)); took["start"] = time.time() - began
            for name, keys in s.STEPS:
                if only and name not in only: continue
                t = time.time()
                try: s.clean(); getattr(s, name)()
                except (Miss, IndexError, KeyError, ValueError, StopIteration, OSError, subprocess.SubprocessError) as e:
                    for k in keys:
                        if k not in s.answers: s.ans(k, None, f"{type(e).__name__}: {e}")
                took[name] = time.time() - t; times.write_text(json.dumps(took))
            s.clean()
        except (Stop, Miss) as e: s.log("STOP", e)
        finally: s.g.close()
        for k in RULES:
            if k not in s.answers: s.ans(k, None, "the launch ended before this step" if k in asked else "not asked, and no good answer from the earlier launch")
        bad = [k for k, a in s.answers.items() if a["answer"] not in GOOD and k not in INFO]
        s.log("RESULT:", "PASS" + "".join(f"; {k}: {a['seen'].split(': ')[0]}" for k, a in s.answers.items() if a["answer"] == GOOD[1]) if not bad else "FAIL " + ", ".join(f"{k} ({s.answers[k]['answer']})" for k in bad)); return s.answers

def fill(out, mod):
    """the game's log reaches its file in blocks: push this launch's lines out before the game ends"""
    return Real(pathlib.Path(out), mod, None).ask("fill")

def all_good(out, steps):
    """every question of these steps has a good answer, in both rounds if some were asked twice (run.sh's TWICE): nothing to wait for, whatever the other steps would say"""
    f = pathlib.Path(out) / "answers.json"; keys = {k for n, ks in Run.STEPS if n in steps for k in ks} - INFO; files = [p for p in (f, f.with_name("answers-round1.json")) if p.exists()]
    return bool(keys) and bool(files) and all(json.loads(p.read_text()).get(k, {}).get("answer") in GOOD for p in files for k in keys)

def needs(out, steps):
    """seconds these steps take again, by the clock of their first time, with a third on top. A step that never ran has no time: None"""
    f = pathlib.Path(out) / "times.json"; t = json.loads(f.read_text()) if f.exists() else {}
    return round(1.33 * sum(t[k] for k in ["start", *steps]) + 10) if steps and all(k in t for k in ["start", *steps]) else None

if __name__ == "__main__":
    import argparse
    p = argparse.ArgumentParser(); p.add_argument("out"); p.add_argument("--mod", required=True); p.add_argument("--settings", required=True); p.add_argument("--only", nargs="*", default=())
    p.add_argument("--prior"); p.add_argument("--again", action="store_true"); a = p.parse_args()
    wrong = set(a.only) - {n for n, _ in Run.STEPS}
    if wrong: sys.exit(f"no such step: {wrong}")
    o = pathlib.Path(a.out).resolve(); r = Run(Real(o, a.mod, a.settings), o).go(a.only, a.prior, a.again)
    sys.exit(any(v["answer"] not in GOOD for k, v in r.items() if k not in INFO))
