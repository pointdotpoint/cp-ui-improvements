"""F56's launch.py on a game drawn at 2560x1440 (CC_SCALE=2): everything between the game and the judge there and back again.
Part 1 needs nothing. Part 2 replays launch 4 of 28 December (2.5 copy, 1280x720) from its saved log and pictures, once as it was and
once as the same game twice as big: same answers, same pictures, every click on the doubled spot. The saved launch isn't in git; without it part 2 is SKIPPED."""
import contextlib, io, json, os, pathlib, re, subprocess, sys, tempfile, types
sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(HERE / "ingame/F56"))
from PIL import Image
import launch
SAVED = pathlib.Path(os.environ.get("F56_SAVED", HERE.parent / "dist/evidence/F56/launch4")); bad = []
def want(ok, what):
    if not ok: bad.append(what)
def big(im, k=2): return im.resize((im.width * k, im.height * k), Image.NEAREST)

# ---- part 1: pointer, places, pictures
for x in range(1, 1279):         # each pixel, odd ones and the edges too
    X, _ = launch.to_game(2, "to", x, 1); want(0 <= X < 2560 and X // 2 == x, f"pointer {x} -> {X}")
want(launch.to_game(2, "by", 1, 0) == (1, 0), "the step aside is doubled")
for x, y in ((0, 0), (1709, 191), (2559, 1439), (1708.5, 190.5)):       # a widget's corner on odd, even and half pixels; its size stays
    a = [float(v) for v in launch.from_game(2, "where row 0", f"{x} {y} 912.0 111.0").split()]; want([a[0] * 2, a[1] * 2, *a[2:]] == [x, y, 912, 111], f"place {x}, {y} -> {a}")
for cmd, a in (("where row 3", "none"), ("where row 3", "ERROR no such row"), ("at", "24 1282.0 400.0"), ("rows", "1 2 3 4")): want(launch.from_game(2, cmd, a) == a, f"{cmd}: '{a}' changed")
want(launch.from_game(1, "where row 0", "854 135 912 111") == "854 135 912 111", "K = 1 changes a place")
for top in (270, 271, 270.5):      # rows of a 2560x1440 list, 74 pixels high and touching, at an even, an odd and a half place: a click on a row's middle or just inside its edge stays on it
    rows = [(1702 + top % 2, top + 74 * i, 912, 111) for i in range(15)]
    for i, r in enumerate(rows):
        x, y, w, h = map(float, launch.from_game(2, f"where row {i}", " ".join(map(str, r))).split()); x1, y1 = x + w * launch.UNIT, y + h * launch.UNIT
        for px, py in (((x + x1) / 2, (y + y1) / 2), (x + 1, y + 1), (x1 - 1, y1 - 1)):
            X, Y = launch.to_game(2, "to", round(px), round(py)); on = [k for k, q in enumerate(rows) if q[0] <= X < q[0] + q[2] / 1.5 and q[1] <= Y < q[1] + q[3] / 1.5]
            want(on == [i], f"a click for row {i} at {px}, {py} (list at {top}) lands on {on}")
im = Image.new("RGB", (1280, 720)); im.putdata([((x * 7 + y * 13) % 256, x % 256, y % 256) for y in range(720) for x in range(1280)])
want(launch.shrink(2, big(im)).tobytes() == im.tobytes(), "a doubled picture isn't the same after shrinking"); want(launch.shrink(1, im) is im, "K = 1 touches a picture")
for at in (100, 101):            # a line one raw pixel wide: the same half brightness on an even and on an odd column, never gone
    r = Image.new("RGB", (400, 40)); r.paste((200, 100, 60), (at, 0, at + 1, 40)); want(launch.shrink(2, r).getpixel((50, 10)) == (100, 50, 30), f"one-pixel line at {at}")

# ---- part 2: launch 4 again
def replay(mod, k):
    """the saved launch through this launch.py, seen by a game k times as big. -> answers, log, pointer events, {picture: bytes}"""
    got = {}; answers = []
    for l in (SAVED / "probe.log").read_text(errors="replace").splitlines():
        m = re.match(r"(c\d+_(\d+)) (.*)", l)
        if not m: continue
        if m[3] == "end": answers.append("\n".join(got.pop(m[1], [])))
        else: got.setdefault(m[1], []).append(m[3])
    events, sent = [], iter(answers); pics = {p.name[:-4]: p for p in SAVED.glob("[1-5]_*.png")}; now = [None]
    def raw(path):
        full = Image.new("RGB", (1280, 720)); full.paste(Image.open(pics[now[0]]), launch.LIST[:2]); big(full, k).save(path)
    def run(a, **_):
        if a[0] == "gamescopectl": raw(a[2])
        elif a[0] == "xdotool": events.append(a[1:])
    class Game(mod.Real):
        def picture(s, name): now[0] = name; return super().picture(name)
    clock = types.SimpleNamespace(**{n: getattr(mod.time, n) for n in ("time", "strftime")}, sleep=lambda t: None)
    was = mod.subprocess, mod.time, mod.pathlib.Path.rename, os.environ.get("CC_SCALE")
    with tempfile.TemporaryDirectory() as d, contextlib.redirect_stdout(io.StringIO()):
        o = pathlib.Path(d); (o / "display").write_text(":0"); (o / "mod").mkdir()
        def answer(tmp, to):         # the game: a command file appears, the next saved answer goes to the log, places in this game's pixels
            me, cmd = tmp.read_text().strip().split(" ", 1); a = next(sent)
            if k != 1 and cmd.startswith("where ") and a != "none": x, y, w, h = a.split(); a = f"{float(x) * k:.6f} {float(y) * k:.6f} {w} {h}"
            if k != 1 and cmd == "at": n, x, y = a.split(); a = f"{n} {float(x) * k:.6f} {float(y) * k:.6f}"
            (o / "mod/out.txt").write_text("".join(f"{me} {l}\n" for l in [*a.splitlines(), "end"]))
        try:
            os.environ["CC_SCALE"] = str(k); mod.subprocess = types.SimpleNamespace(run=run, SubprocessError=subprocess.SubprocessError); mod.time = clock; mod.pathlib.Path.rename = answer
            r = mod.Run(Game(o, o / "mod", "none"), o); a = r.go(["place", "hair", "x", "speed"])
        finally:
            mod.subprocess, mod.time, mod.pathlib.Path.rename = was[:3]; os.environ.pop("CC_SCALE"); was[3] and os.environ.update(CC_SCALE=was[3])
        return a, re.sub(r"^\S+ ", "", (o / "answers.log").read_text(), flags=re.M), events, {p.name: p.read_bytes() for p in o.glob("*.png")}, len(list(sent))

if not (SAVED / "probe.log").exists(): print("SKIPPED part 2: no saved launch at", SAVED)
else:
    real = json.loads((SAVED / "answers.json").read_text()); a1, log1, ev1, pic1, left = replay(launch, 1); asked = [k for k, v in real.items() if v["answer"] == "YES"]
    want(len(asked) == 6 and all(a1[k]["answer"] == "YES" and a1[k]["seen"] == real[k]["seen"] for k in asked), "the replay doesn't give launch 4's own answers"); want(left == 0, f"{left} saved answers not asked for")
    want({n: b for n, b in pic1.items()} == {p.name: p.read_bytes() for p in SAVED.glob("[1-5]_*.png")}, "the pictures aren't launch 4's, byte for byte")
    def differs():
        """what is not the same when the game is twice as big"""
        a2, log2, ev2, pic2, left = replay(launch, 2); out = [f"answer {k}" for k in a1 if a1[k] != a2[k]]
        if left: out.append(f"{left} saved answers not asked for")
        if "2.000 of its units" not in log2 or log2.replace("2.000 of its units", "1.000 of its units") != log1: out.append("log")
        if {n: b for n, b in pic2.items() if "_raw" not in n} != pic1: out.append("pictures")
        raws = {n[:-8]: Image.open(io.BytesIO(b)) for n, b in pic2.items() if "_raw" in n}
        if any(r.size != (760, 1238) for r in raws.values()) or {n: r.reduce(2).tobytes() for n, r in raws.items()} != {n[:-4]: Image.open(io.BytesIO(b)).tobytes() for n, b in pic1.items() if "_side" not in n}: out.append("raw pictures")
        if ev2 != [["mousemove", str(int(e[1]) * 2), str(int(e[2]) * 2)] if e[0] == "mousemove" else e for e in ev1]: out.append("pointer")
        return out
    for x in differs(): want(False, "at 2560x1440 another " + x)
    # each mistake one could make at the edge has to be noticed, and as what it is
    for name, f, sign in (("to_game", lambda K, kind, x, y: (x, y), "pointer"), ("to_game", lambda K, kind, x, y: (x * K, y * K), "pointer"), ("from_game", lambda K, cmd, a: a, "off course"), ("shrink", lambda K, im: im, "pictures"),
                          ("from_game", lambda K, cmd, a: " ".join(str(float(v) / K) for v in a.split()) if cmd.startswith("where ") and a != "none" else a, "answer place")):
        keep = getattr(launch, name); setattr(launch, name, f)
        try: d = differs()
        except Exception as e: d = [f"off course ({type(e).__name__})"]        # it asks other things than the saved launch did
        finally: setattr(launch, name, keep)
        print(f"  deliberate mistake in {name}: {', '.join(d) or 'NOT NOTICED'}"); want(any(x.startswith(sign) or x.startswith("off course") for x in d), f"a broken {name} isn't noticed")
    print(f"launch 4 replayed: {len(ev1)} pointer and key events, {len(pic1)} pictures, answers {', '.join(asked)}")
for b in bad[:12]: print("FAIL:", b)
print("RESULT:", "FAIL" if bad else "PASS")
