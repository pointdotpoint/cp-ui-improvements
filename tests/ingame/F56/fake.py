"""TEST ONLY. A stand-in for the game and its probe, to rehearse launch.py without either: answers the
probe's commands and takes the pointer, keys and controller as the menu should. `fault` breaks one thing."""
import io, pathlib, random, re
import launch
from launch import LIST, Miss, look, slant

# launch 2's own list, 51 rows: internal name, kind, value, what the search finds it by
SAVED = [l.split(";") for l in (pathlib.Path(__file__).parent / "rows.txt").read_text().splitlines()]
ROWS = [(n, k, w) for n, k, _, w in SAVED]
FAULTS = {  # what is broken -> the answers that have to change
    "": {}, "bright": {"look": "NO"}, "launch3": {"look": "NO"}, "x_dead": {"x": "NO"}, "keys_dead": {"erase": "NO"}, "x_typing": {"x": "NO"}, "stays_open": {"erase": "NOT ANSWERED"}, "f_reaches": {"q1": "NO", "q1_guard": "YES"}, "handled_reaches": {"q1_guard": "YES"}, "enter_stays": {"q1": "NO", "finish": "NO"},
    "click_stays": {"q2_row": "NO", "q2_empty": "NO", "q2_minimize": "NO"}, "q_turns": {"letters": "NO", "q2_empty": "NO"}, "q_dead": {"q2_empty": "NO", "pad_picker": "NO"},
    "sideways": {"q3_1": "NO", "q3_3": "NO", "q3_4": "NO"}, "gap": {"q3_1": "NO", "q3_3": "NO", "q3_4": "NO"}, "no_line": {"nothing": "NO"},
    "grid_turns": {"grid_qe": "NO"}, "grid_enter_stays": {"grid_enter": "NO"}, "bar_over_picker": {"picker": "NO"}, "esc_asks": {"esc": "NO"},
    "refresh_shows": {"refresh": "NO"}, "wrong_rows": {"refresh": "NO"}, "swaps": {}, "swaps_ours": {"refresh": "NO"},
    "picker_half": {"picker": "NO"}, "no_reach": {"picker": "NOT ANSWERED", "picker_guard": "YES"}, "guard_blocks": {"picker": "NO", "picker_guard": "YES"}, "off20": {}, "pixels": {}, "unreported": {}, "never_lit": {}, "lies": {}, "no_space": {"erase": "NOT ANSWERED"}, "click_unseen": {}, "click_unseen_slow": {"click_ms": "NO"}, "fresh_slow": {"click_ms": "NO"}, "accents_off": {"accents": "NO"},
    "first_slow": {}, "slow_median": {"key_frames": "NO"}, "game_spikes": {}, "few_frames": {"key_frames": "NOT ANSWERED"}, "pad_hidden": {"q4": "NO"}, "pad_dead": {"q4": "NOT ANSWERED", "pad_picker": "NOT ANSWERED"}, "slow_key": {"key_ms": "NO"},
    "slow_click": {"click_ms": "NO"}, "slow_frame": {"key_frames": "NO"}, "busy": {"idle_calls": "NO"}, "blind": {"idle_calls": "NOT ANSWERED"},
    "costly": {"idle_frames": "NO"}, "noisy": {"idle_frames": "NO COST FOUND"}, "user_plays": {"q4": "NOT ANSWERED", "pad_picker": "NOT ANSWERED"}, "capped": {"idle_frames": "NOT ANSWERED"}, "crooked": {"place": "NO"}, "dies": None,
    "f_finishes": {k: "NOT ANSWERED" for k in launch.RULES} | {"finish": "NO"}, "enter_finishes": {k: "NOT ANSWERED" for k in launch.RULES} | {"finish": "NO"}, "next_unlit": {"finish": "NOT ANSWERED"},
    "pad_locks": {"pad_picker": "NO"}, "pad_needs_dpad": {}, "pad_a_dead": {"pad_picker": "NOT ANSWERED"}}

class Fake:
    def __init__(s, fault=""):
        s.f, s.p, s.q, s.t = fault, (640, 60), (640, 60), 0       # p: where the driver sent the pointer, q: where the game has it, one event late
        s.popup = False; s.notes = ""; s.click = "none"; s.clicks = s.moves = 0; s.guard = True; s.lit = None; s.names = [list(r) for r in ROWS]
        s.off = [-20, -10] if fault == "off20" else [0, 0]        # the game's pointer against the driver's: xdotool doesn't hear when the game moves it
        s.r = [{"value": int(v), "vis": True, "small": False} for *_, v, _ in SAVED]; s.text = s.gtext = ""
        s.typing = s.grid = s.gtyping = s.picker = s.question = False; s.bar = True; s.yaw = 0; s.c = {}; s.pads = None; s.plugged = s.locked = s.gone = False; s.stretch = 0; s.sent = []
    def tick(s, k, n=1): s.c[k] = s.c.get(k, 0) + n
    # ---- places, in units of 3840; the probe gets them as the game gives them: the place in pixels, the size in units
    def box(s, what, i=0):
        # launch 1's own numbers, times 3 for the places: bar 850.67 95 913x90, X 1125 95 90x90, first row 843.33 135 964x300, its frame 850.67 168.33 934x205;
        # the bar 10 units further right since then
        if what == "bar": return (2562 + (40 if s.f == "crooked" else 0), 285, 3475 + (40 if s.f == "crooked" else 0), 375)
        if what == "clear": return (3385, 285, 3475, 375)
        if what == "gridbox": return (3000, 300, 3400, 390)
        if what == "finish": return (300, 1920, 720, 2010)
        if not s.r[i]["vis"]: return (0, 0, 0, 0)
        few = sum(r["vis"] for r in s.r) < 5; first = s.r[0]["vis"]; n = sum(r["vis"] for r in s.r[:i]); left = 2562 + (100 if s.f == "sideways" and few else 0)
        top = 405 + 224 * n + (100 if first and i else 0) + (60 if s.f == "gap" and few else 0); y = top + (100 if i == 0 else 0)      # the first row has the game's warning above it
        return {"row": (left - 32, top, left + 932, y + 200), "frame": (left - 10, y, left + 924, y + 205), "next": (left + 600, y + 130, left + 913, y + 200), "prev": (left, y + 130, left + 300, y + 200),
                "grid": (left + 310, y + 130, left + 590, y + 200), "color": (left + 310, y + 130, left + 590, y + 200), "toggle": (left + 5, y + 40, left + 45, y + 80)}[what]
    def on(s, what, i=0):
        a, b, c, d = s.box(what, i); x, y = s.q[0] * 3, s.q[1] * 3; return a <= x <= c and b <= y <= d
    def at(s, what): return next((i for i, r in enumerate(s.r) if r["vis"] and s.on(what, i)), None)
    # ---- the probe
    def ask(s, cmd, secs=0):
        w, *a = cmd.split(); s.t += 1; b = lambda v: str(bool(v)).lower()
        if s.f == "dies" and s.t > 150:
            from launch import Stop
            raise Stop("the game ended: CRASH")
        if w == "ready": return f"ready={b(not s.gone)}"
        if s.gone and w not in ("counts", "notes"): return "ERROR no menu"
        if w == "state":
            v = dict(text=s.text.upper(), typing=b(s.typing), focused=b(s.typing), barvisible=b(not s.picker or s.f == "bar_over_picker"), barhovered=b(s.on("bar") and not s.grid and not s.popup), clear=b(s.text), clearhovered=b(s.text and s.on("clear")),
                     nomatch=b(s.text and not any(r["vis"] for r in s.r) and s.f != "no_line"), grid=b(s.grid), gridtext=s.gtext.upper(), gridtyping=b(s.gtyping), gridhovered=b(s.grid and s.on("gridbox")),
                     picker=b(s.picker), question=b(s.question), randomize="false", inputoff="false", nexthovered=b(s.on("finish") and not s.grid and not s.popup and s.f != "next_unlit"), previewoff=b(s.typing or s.gtyping or s.locked or s.f == "q_dead" and s.t > 60), yaw=str(s.yaw), scroll="0.0", pad="false", repeat="false")
            return ";".join(f"{k}={x}" for k, x in v.items())
        if w == "rows":
            hint = s.at("row") if s.pads is None else s.pads
            return "\n".join(f"{i};{n};{k};{r['value']};{b(r['vis'])};{b(hint == i)};{b(s.pads is None and s.at('next') == i or s.at('prev') == i)};{b(k == 'grid' and s.at('grid') == i)};{b(r['small'])};{'color' if s.lit == i else 'toggle' if s.at('toggle') == i else '-'}" for i, ((n, k, _), r) in enumerate(zip(s.names, s.r)))
        if w == "names":
            for x in s.r: x["vis"] = True
            return "\n".join(n for *_, n in s.names)
        if w == "where": x0, y0, x1, y1 = s.box(a[0], int(a[1])); return f"{x0 / 3} {y0 / 3} {x1 - x0} {y1 - y0}"
        if w == "notes": a, s.notes = f"notes {s.notes}", ""; return a
        if w == "set": s.filter(a[0] if s.f == "accents_off" else a[0].replace("á", "a").replace("ï", "i")); return "ok"
        if w == "at" and s.f == "lies" and s.t > 60: return f"{s.moves} 300 300"
        if w == "at": k = 1 if s.f == "pixels" else 3; return "0 0 0" if s.f == "unreported" else f"{s.moves} {s.q[0] * k} {s.q[1] * k}"
        if w == "guard": s.guard = a[0] == "on"; return f"guard={b(ROWS[int(a[1])][1] == 'color')}"
        if w == "click":
            if a: s.click = "none"; return "loop=0.1 us"
            c, s.click = s.click, "none"; return "none" if s.f.startswith("click_unseen") else c
        if w == "empty": s.filter(""); return "ok"
        if w == "counts":
            c, s.c = s.c, {}
            if s.f == "blind": c.pop("own", None)
            return "counts " + ";".join(f"{k}={v}" for k, v in c.items())
        if w == "time": return "ms=" + ("1.4" if s.f == "slow_key" and a[0] == "keys" or s.f in ("click_unseen_slow", "fresh_slow") and a[0] == "fresh" else "0.3")
        if w == "bar": s.bar = a[0] == "on"; s.stretch += 1; return "ok"
        if w == "frames" and a[0] in ("typing", "quiet"): return "ok"
        if w == "frames" and a[0] == "start": s.fr = 0; s.offs = getattr(s, "offs", 0) + (not s.bar); return "ok"
        if w == "frames":
            if s.stretch and s.bar and s.f == "busy": s.tick("own", 900)
            m = 6.0 + .002 * s.stretch + (.08 if s.f == "costly" and s.bar else 0)
            if s.f == "noisy": m = 6.1 if s.bar else 6.0 + .2 * (s.offs % 2)
            n = 40 if s.f == "few_frames" else s.fr; spike = s.f == "game_spikes"
            return (f"all n=3000 median={m} p95=7 p99=8 max=14\nkeys n={n} median={7.3 if s.f == 'slow_median' else 6.1} p95=7 p99={13 if s.f == 'slow_frame' else 8} max={27 if spike else 9}\n"
                    f"quiet n=3400 median=6.0 p95=7 p99=8 max={31 if spike else 14}\nafter n=900 median=6.0 p95=7 p99=8 max=9" + ("\nlong 27.10 frame=2 ran=OnInput,Filter text=HAIR" if spike else ""))
        raise AssertionError(f"the probe has no '{cmd}'")
    # ---- the menu
    def filter(s, t):
        s.text = t; s.tick("own"); s.fr = getattr(s, "fr", 0) + 3
        for r, (*_, n) in zip(s.r, s.names): r["vis"] = all(w in n for w in t.split())
    def leave(s): s.typing = s.gtyping = False
    def step(s, handled=False):
        i = s.at("next")
        if i is None: return
        s.tick("button"); 
        if handled: s.tick("handled")
        if not handled or s.f == "f_reaches": s.r[i]["value"] += 1
    def sleep(s, t): pass
    def move(s, x, y):
        for kind, X, Y, _ in launch.path(s.p, (x, y)): s.event(kind, X, Y)
    def event(s, kind, x, y):
        s.q = tuple(min(max(p + o, 0), m) for p, o, m in zip(s.p, s.off, (1279, 719))); s.off = [q - p for q, p in zip(s.q, s.p)]      # the game's pointer stops at the edge
        s.p = (x, y) if kind == "to" else (s.p[0] + x, s.p[1] + y); s.pads = None; s.moves += 1
        if s.picker: return
        on = s.at("color"); s.lit = on if on is not None and s.names[on][1] == "color" and s.f != "never_lit" else None
    def button(s):
        if s.question or s.picker or s.popup: return
        if s.grid:
            if s.on("gridbox"): s.gtyping = True
            return
        if s.on("clear") and s.text and s.f != "x_dead" and not (s.f == "x_typing" and s.typing): s.filter(""); return
        if s.on("bar"):
            if not s.typing: s.clicks += 1; s.tick("own"); s.tick("barclick"); s.click = f"ms={1.4 if s.f == 'slow_click' else 9.0 if s.f == 'first_slow' and s.clicks == 1 else .9} ran=ReadRows,Filter"
            s.typing = True; return
        if s.f != "click_stays": s.leave()
        if s.at("toggle") is not None: i = s.at("toggle"); s.r[i]["small"] = not s.r[i]["small"]
        elif s.at("next") is not None: s.step()
        elif s.at("grid") is not None and ROWS[s.at("grid")][1] == "grid": s.grid, s.gtext = True, ""; s.leave()
        elif s.at("color") is not None and ROWS[s.at("color")][1] == "color":
            s.pickers = getattr(s, "pickers", 0) + 1; held = s.f == "guard_blocks" and s.guard; s.owner = s.at("color")
            if s.f == "no_reach" and s.pickers == 5: s.notes += "released on something handled false lastkey false | "; return
            s.picker = not held and (s.f != "picker_half" or s.pickers % 3 > 0); s.notes += f"released on color handled {str(held).lower()} lastkey {str(held).lower()} | " + ("" if held else "button: handled false heldback false false>true | ")
    def key(s, k, held=0):
        busy = s.typing or s.gtyping; s.sent.append((k, busy))
        if s.popup: s.popup = k != "Return"; return
        if k == "Escape":
            if s.question: s.stuck = getattr(s, "stuck", 0) + 1; s.question = s.f == "stays_open" and s.stuck < 6      # Esc after Esc does nothing
            elif s.picker:      # the game puts its pointer on the row the window was opened from
                s.picker = False; x0, y0, x1, y1 = (v / 3 for v in s.box("row", s.owner)); s.q = ((x0 + x1) / 2, (y0 + y1) / 2); s.off = [s.q[0] - s.p[0], s.q[1] - s.p[1]]
            elif s.gtyping: s.gtyping = False
            elif s.grid: s.grid = False
            elif s.typing:
                s.typing = False; s.question = s.f == "esc_asks"
            else: s.question = True
            return
        if k == "Return":
            assert busy, "Enter outside a box would leave the creator"
            if s.gtyping: s.gtyping = s.f == "grid_enter_stays"
            else: s.typing = s.f == "enter_stays"; s.click_key(k)
            return
        if k == "f": assert busy, "F outside a box would leave the creator"
        if k == "q" or k == "e":
            if not busy and not s.locked and not (s.f == "q_dead") or s.typing and s.f == "q_turns" or s.gtyping and s.f == "grid_turns": s.yaw += 9; s.tick("rotate")
        if k == "r" and not busy:
            for r in s.r: r["value"] += 1
            if s.f == "refresh_shows": s.r[0]["vis"] = True
            if s.f == "swaps" or s.f == "swaps_ours" and s.text: s.names[7:11] = s.names[8:11] + [s.names[7]]
            if s.f == "wrong_rows" and s.text: s.names[4][2] = "bald"
        if s.gtyping: s.gtext += k if len(k) == 1 else ""
        elif s.typing:
            if s.f == "keys_dead" and k == "BackSpace": return
            if s.f == "no_space" and k == " ": return
            s.filter(s.text[:-1] if k == "BackSpace" else s.text + (k if len(k) == 1 else ""))
            if k == "f": s.click_key(k)
    def click_key(s, k):
        if s.on("finish"):
            s.tick("next")
            if s.f == {"f": "f_finishes", "Return": "enter_finishes"}[k]: s.tick("finished"); s.gone = True
        if s.f in ("f_reaches", "handled_reaches"): s.step(True)
    def type(s, t):
        for c in t: s.key(c)
    def picture(s, name): pass
    def look(s, name, bar, frame):
        from PIL import Image
        im = Image.new("RGB", (1280, 720), (43, 30, 37)); s.draw(im); f = io.BytesIO(); im.crop(LIST).save(f, "png"); return look(f, bar, frame)
    def draw(s, im):
        """the bar and the first row as the game shows them: slanted, the row's line inside its picture's clear edge"""
        b, r = [v / 3 for v in s.box("bar")], [v / 3 for v in s.box("frame")]; dull = (109, 57, 55)
        def cell(x0, y0, x1, y1, line, fill):
            x0, x1 = round(x0), round(x1)
            for x in range(x0, x1 + 1):
                a, z = round(y0 - slant(x, y0)), round(y1 - slant(x, y1))
                for y in range(a, z + 1): im.putpixel((x, y), line if x in (x0, x1) or y in (a, z) else fill)
        line, fill = {"bright": ((239, 124, 113), (38, 31, 40)), "launch3": ((125, 64, 64), (105, 50, 54))}.get(s.f, (dull, (76, 39, 44)))        # launch 1's bar, launch 3's bar
        cell(*b, line, fill); arrows = (79, 40, 45) if s.f == "launch3" else (76, 39, 44)
        cell(r[0] + 3.5, r[1], r[2] - 3.5, r[1] + .62 * (r[3] - r[1]), dull, (54, 30, 36)); cell(r[0] + 3.5, r[1] + .64 * (r[3] - r[1]), r[2] - 3.5, r[3], dull, arrows)
    def limits(s): return {"VSync": "UI-Settings-Video-QualitySetting-" + ("On" if s.f == "capped" else "Off"), "MaximumFPS_OnOff": False}   # as the game writes it
    def pad(s, cmds):
        assert re.fullmatch("dpad (up|down)|tap A", cmds), cmds
        if s.f == "user_plays": raise Miss("no virtual controller: another game is open")
        s.plugged = True
        if s.f == "pad_dead": return
        if cmds == "tap A":
            i = s.pads if s.pads is not None else s.at("color")
            if i is None or s.names[i][1] != "color" or s.f == "pad_a_dead" or s.f == "pad_needs_dpad" and s.pads is None: s.leave(); return        # a click anywhere leaves the bar
            s.picker, s.owner, s.locked = True, i, s.f == "pad_locks" and s.typing; s.leave(); s.notes += "button: handled false heldback false false>true | "; return
        order = [i for i, r in enumerate(s.r) if r["vis"] or s.f == "pad_hidden"]; now = s.pads if s.pads is not None else s.at("row"); s.pads = now
        k = order.index(now) + (1 if cmds.endswith("down") else -1); s.pads = order[max(0, min(len(order) - 1, k))]
    def close(s):
        if not s.plugged: return
        s.pads, s.plugged, s.popup = None, False, True; return True
