"""TEST ONLY, inside sandbox/rehearse.sh. The made-up game: the way to the appearance page and out again with saved
screenshots, the page itself from fake.py. Input comes from client.py (xdotool, gamescopectl, the controller), the
probe's questions from cet_stub.lua."""
import json, os, pathlib, shutil, socket, sys, threading, time
sys.path.insert(0, os.environ["F56"]); import fake
E = pathlib.Path(os.environ["EV"]); B = E / "g251-smoke/run1"; W = pathlib.Path("/tmp/w"); lock = threading.Lock()
PIC = dict(menu="01", start="02", diff="03", life="04", body="05", ident="06", rows="25_esc_up", dlg="36_back", qdlg="37_left")
GO = {"menu": [(163, 327, "start"), (164, 661, "off")], "start": [(404, 587, "diff")], "diff": [(342, 588, "life")], "life": [(632, 300, "body")],
      "body": [(795, 350, "ident")], "ident": [(88, 621, "rows")], "rows": [(158, 626, "ident")]}
BACK = {"start": "menu", "diff": "start", "life": "diff", "body": "life", "ident": "dlg"}
OLD = os.environ.get("WHICH") == "copy231"      # 2.31: the body choice leads straight to the list, no CUSTOMIZE YOUR LOOK above it, Esc on it asks to leave
if OLD: GO |= {"body": [(470 if os.environ.get("NAV_BODY") == "m" else 795, 350, "rows")], "rows": [], "dlg": [(657, 420, "body")]}
page = fake.Fake(os.environ.get("FAULT", "")); st = ["menu"]; p = [640, 360]; log = open(W / "world.log", "w", buffering=1)
K = 1; size = ""      # the 2.31 copy draws the size its settings file says, in a 2560x1440 window (#1046)
if OLD:
    f = next((pathlib.Path.home() / ".local/share/Steam/steamapps/compatdata/3918684544").rglob("UserSettings.json"))
    size = next(o["value"] for g in json.loads(f.read_text())["data"] for o in g.get("options", []) if o["name"] == "Resolution"); K = 2; log.write(f"draws {size}\n")
def sized(f):
    if K == 1: return
    from PIL import Image
    im = Image.open(f).convert("RGB")
    if size == "2560x1440": big = im.resize((2560, 1440), Image.NEAREST)
    else: big = Image.new("RGB", (2560, 1440)); big.paste(im.resize((1152, 720)), (704, 360))
    big.save(f, "png")
def off(): st[0] = "off"; log.write("off\n"); (W / "off").touch()
def act(a):
    c = a[0]; on = st[0] == "rows"
    if c == "pad": page.pad(a[1]); return
    if c == "screenshot":
        f = pathlib.Path(a[1]); shutil.copy(B / (PIC["dlg" if OLD and on and page.question else st[0]] + ".png"), f) if st[0] in PIC else shutil.copy(B / "01.png", f)
        if on and not (OLD and page.question):
            from PIL import Image
            im = Image.open(f).convert("RGB"); page.draw(im)
            if OLD: im.paste((20, 20, 28), (985, 44, 1210, 84))
            if os.environ.get("UNSEEN"): im.paste((20, 20, 28), (985, 110, 1023, 585))      # no grid button to be recognized by
            im.save(f, "png")
        sized(f); return
    if c in ("mousemove", "mousemove_relative"):
        to = c == "mousemove"; x, y = (int(v) / K for v in a[-2:]); p[:] = [x, y] if to else [p[0] + x, p[1] + y]; page.event("to" if to else "by", x, y)
    elif c == "mousedown":
        if OLD and on and page.question: st[0] = "dlg"; page.question = False
        go = next((n for x, y, n in GO.get(st[0], ()) if abs(p[0] - x) < 25 and abs(p[1] - y) < 14), None)
        if go: log.write(f"{st[0]} -> {go}\n"); st[0] = go; off() if go == "off" else None
        elif on: page.button()
    elif c == "keydown":
        k = a[1]
        if st[0] == "dlg":
            if k == "Return": st[0] = "body"
            elif k == "Escape": st[0] = "ident"
        elif on: page.key(k)
        elif k == "Escape" and st[0] in BACK: st[0] = BACK[st[0]]
    elif c == "type": assert on, "typed off the page"; page.type(a[-1])
def serve():
    s = socket.socket(socket.AF_UNIX); s.bind(str(W / "s")); s.listen(8)
    while True:
        c, _ = s.accept(); a = json.loads(c.makefile().readline())
        with lock:
            try: act(a); r = b"ok\n"
            except Exception as e: r = f"{type(e).__name__}: {e}\n".encode(); log.write("ERROR " + repr(a) + " " + r.decode())
        c.sendall(r); c.close()
def probe():
    q, w = open(W / "lq"), open(W / "la", "w", buffering=1)
    for line in q:
        with lock:
            c = line.strip()
            if c == "tick": n = page.c; page.c = {}; a = ("0.027 " if page.f == "game_spikes" and "own" in n else "0.006 ") + " ".join(f"{k}={v}" for k, v in n.items() if k != "own" or page.f != "blind")
            elif c == "ready": a = "true" if st[0] == "rows" and page.f != "nobar" else "false"
            elif c.startswith("bar "): page.bar = c == "bar on"; a = "ok"
            else: a = page.ask(c)
            if K != 1 and c.startswith("where ") and a.count(" ") == 3: x, y, z, h = a.split(); a = f"{float(x) * K} {float(y) * K} {z} {h}"
            if K != 1 and c == "at": n, x, y = a.split(); a = f"{n} {float(x) / 3 * K} {float(y) / 3 * K}"
        w.write(a.replace("\n", "\\n") + "\n")
        if c == "tick": time.sleep(.004)
for f in ("lq", "la"): os.mkfifo(W / f)
threading.Thread(target=serve, daemon=True).start(); threading.Thread(target=probe, daemon=True).start()
while st[0] != "off": time.sleep(.1)
time.sleep(1)
