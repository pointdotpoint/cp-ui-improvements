"""Rehearses F56's launch script (tests/ingame/F56/launch.py) against a stand-in game: with everything
right all answers are YES; each deliberate fault changes its own answers and no other. Then compares
the names both sides use: the driver's commands with the probe's, the probe's with the mod's source."""
import contextlib, io, json, pathlib, re, sys, tempfile
sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent; DIR = HERE / "ingame/F56"; sys.path.insert(0, str(DIR))
import fake, launch

def rehearse(fault):
    g = fake.Fake(fault)
    with tempfile.TemporaryDirectory() as d, contextlib.redirect_stdout(io.StringIO()) as log:
        r = launch.Run(g, pathlib.Path(d)).go()
    return {k: a["answer"] for k, a in r.items()}, log.getvalue()

def names_agree():
    bad = []
    py, lua, reds = (DIR / "launch.py").read_text(), (DIR / "cet/init.lua").read_text(), (DIR / "reds/ccui_f56_probe.reds").read_text()
    src = "\n".join(p.read_text(encoding="utf-8") for p in (HERE.parent / "src").rglob("*.reds"))
    sent = set(re.findall(r'ask\(f?"([a-z]+)', py)); have = set(re.findall(r"function run\.(\w+)", lua))
    if sent != have: bad.append(f"commands: driver {sorted(sent)}, probe {sorted(have)}")
    for m in set(re.findall(r"probe\(\):(\w+)|\bp:(\w+)", lua)):
        if f"public func {m[0] or m[1]}(" not in reds: bad.append(f"no {m[0] or m[1]} in the probe's reds")
    for cls, f in re.findall(r'\{ "(CCUI\w+)", "(\w+)" \}', lua):
        body = re.search(rf"class {cls} .*?\n}}", src, re.S)
        if not body or f"func {f}(" not in body.group(0): bad.append(f"the mod has no {cls}.{f}")
    if not re.search(r"class CCUISearchBar extends TextInput", src): bad.append("the bar isn't Codeware's TextInput any more")
    state = set(re.findall(r"[;\"](\w+)=\\\(", reds)); asked = set(re.findall(r'(?:on\(|state\(\)\[|\b[tuab]\[)"(\w+)"', py)) - {"name", "value", "visible", "hint", "i", "kind", "answer"}
    if asked - state: bad.append(f"the probe's state has no {sorted(asked - state)}")
    if set(re.findall(r"(\w+)=", fake.Fake().ask("state"))) != state: bad.append("the stand-in's state differs from the probe's")
    for w in set(re.findall(r"\bm_ccui\w+|\bCCUI_\w+", reds)):
        if w not in src: bad.append(f"the mod has no {w}")
    keys = {k for _, ks in launch.Run.STEPS for k in ks}
    if keys != set(launch.RULES): bad.append(f"rules without a step: {keys ^ set(launch.RULES)}")
    return bad

def other_games():
    """the virtual controller's check, on made-up process lists"""
    E = "Cyberpunk" + "2077.exe"; copy, steam = "/mnt/ssd_1tb/Cyberpunk 2077 2.5", "/home/u/.local/share/Steam/steamapps/common/Cyberpunk 2077"
    hidden, theirs, older = rf"Z:\mnt\ssd_1tb\Cyberpunk 2077 2.5\bin\x64\{E}", rf"S:\common\Cyberpunk 2077\bin\x64\{E}", rf"Z:\mnt\ssd_1tb\Cyberpunk 2077 2.31\bin\x64\{E}"
    bad = []
    for own, running, refuse in ((copy, [hidden], False), (copy, [], False), (copy, [hidden, theirs], True), (copy, [theirs], True), (copy, [hidden, older], True), (steam, [], True)):
        with tempfile.TemporaryDirectory() as d:
            for i, a in enumerate(["/usr/bin/bash", *running]): (pathlib.Path(d) / str(i + 10)).mkdir(); (pathlib.Path(d) / str(i + 10) / "cmdline").write_bytes(a.encode() + b"\0-x\0")
            if bool(launch.other_game(own, d)) != refuse: bad.append(f"other_game({own}, {running}): wanted {refuse}")
    return bad

def as_in_launch_1():
    """launch 1's mistake, sizes added to places without scaling them: this stand-in has to notice"""
    was = launch.UNIT
    try: launch.UNIT = 1; got, log = rehearse("")
    finally: launch.UNIT = was
    return [] if got["x"] != "YES" and "RESULT: PASS" not in log else ["the units mixed up as in launch 1: passed"]

def as_in_launch_2():
    """launch 2's mistake: small buttons clicked where the driver SENT the pointer, without the game's word. The stand-in's game moves its own
    pointer when the picker closes, so that has to miss; read back and corrected, the same page has to be hit every time"""
    over = launch.Run.over
    def blind(s, what, i=0):
        if what not in ("color", "toggle"): return over(s, what, i)
        a = s.where(what, i); s.g.move(round((a[0] + a[2]) / 2), round((a[1] + a[3]) / 2))
    bad = []
    try: launch.Run.over = blind; got, log = rehearse("")
    finally: launch.Run.over = over
    if got["picker"] == "YES" or got["place"] != "YES" or "RESULT: PASS" in log: bad.append(f"launch 2's misses aren't reproduced: picker {got['picker']}")
    return bad

def said():
    """the answer has to say WHAT is wrong: a pointer that is off, a picker that opens only sometimes, a wrap that blocks, a slow first click"""
    bad = []
    for fault, key, words in (("off20", None, "the game's pointer: 3.000 of its units a pixel, off by -19, -10"), ("", None, "off, corrected"), ("unreported", None, "not reported in a way"), ("picker_half", "picker_guard", "it fails without the wrap too"), ("", "picker", "opened 12 of 12, reached the button 12"), ("", "picker_guard", "not asked"), ("picker_half", None, "off, after the corner 1, -1"), ("no_reach", "picker", "opened 11 of 12, reached the button 11"),
                              ("picker_half", "picker", "opened 8 of 12, reached the button 12"), ("guard_blocks", "picker_guard", "ONLY with the wrap on it fails"), ("guard_blocks", "picker", "opened 0 of 12, reached the button 12"), ("guard_blocks", "picker_guard", "without the wrap: opened 12 of 12"), ("first_slow", "click_ms", "the very first 9.000"),
                              ("game_spikes", "key_frames", "27.10 ms, frame 2 of the key, ran OnInput,Filter, text 'hair', 8 rows show"), ("never_lit", None, "doesn't light up; the game's pointer is inside it"), ("lies", None, "from here on without the pointer's report"), ("fresh_slow", "click_ms", "median of 12 clicks 0.900 ms"), ("fresh_slow", "click_ms", "nothing is remembered, as on the first click, 1.400"), ("click_unseen", "click_ms", "launch 2's way decides"), ("swaps", "refresh", "sedth_eyes_op_1 -> sedth_eyes_op_2")):
        _, log = rehearse(fault); lines = [l for l in log.splitlines() if key is None or f" {key} |" in l]
        if not any(words in l for l in lines): bad.append(f"{fault or 'nothing broken'}: nowhere says '{words}'\n" + "\n".join(lines[-3:]))
    return bad

def few_steps():
    """launch 3: only the open steps, launch 2's good answers for the rest; a rerun that would take too long is refused"""
    bad = []
    with tempfile.TemporaryDirectory() as d, contextlib.redirect_stdout(io.StringIO()):
        o = pathlib.Path(d); p = o / "prior.json"; steps = ["q1", "q2_minimize", "picker", "speed", "key_frames", "refresh"]
        old = {k: {"answer": "YES", "rule": "", "seen": "x"} for k in launch.RULES if k != "picker_guard"}; old["picker"]["answer"] = "NO"; p.write_text(json.dumps(old))
        r = launch.Run(fake.Fake(""), o).go(steps, p); fine = "RESULT: PASS" in (o / "answers.log").read_text()
        if not fine or len(r) != len(launch.RULES) or not r["place"]["seen"].startswith("(earlier") or r["picker"]["seen"].startswith("(earlier"): bad.append("the open steps with the earlier answers")
        old["place"]["answer"] = "NO"; p.write_text(json.dumps(old)); r = launch.Run(fake.Fake(""), o).go(steps, p)
        if r["place"]["answer"] != "NOT ANSWERED": bad.append("an earlier NO was taken over")
        (o / "times.json").write_text(json.dumps({"start": 6, "picker": 120}))
        if launch.needs(o, ["picker"]) != 178 or launch.needs(o, ["picker", "q1"]) is not None or launch.needs(o, []) is not None: bad.append(f"times: {launch.needs(o, ['picker'])}")
        r = launch.Run(fake.Fake("picker_half"), o).go(["picker"], again=True)
        if r["picker"]["answer"] != "NO" or r["q1"]["answer"] != "YES": bad.append("a rerun")
    return bad

if __name__ == "__main__":
    fails = names_agree() + other_games() + as_in_launch_1() + as_in_launch_2() + said() + few_steps(); right, log = rehearse("")
    want = {k: "YES" for k in launch.RULES} | {"q1_guard": "NO", "picker_guard": "NO"}
    if right != want: fails.append(f"nothing broken: { {k: v for k, v in right.items() if want[k] != v} }\n{log}")
    for fault, change in fake.FAULTS.items():
        got, log = rehearse(fault)
        if change is None:
            if "RESULT: PASS" in log or len(got) != len(want): fails.append(f"{fault}: passed")
        elif got != want | change: fails.append(f"{fault}: { {k: (v, (want | change)[k]) for k, v in got.items() if v != (want | change)[k]} }")
    for f in fails: print("FAIL:", f)
    print("RESULT:", "FAIL" if fails else "PASS")
