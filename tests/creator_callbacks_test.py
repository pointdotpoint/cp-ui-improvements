"""No key typed in a search box may press a button of the game's creator menu (KeyGuard.reds).

The list of buttons isn't made by hand: it is read from the game's own scripts, for each patch the mod supports. Put them, decompiled,
into dist/vanilla (git-ignored, they belong to the game):
    redscript-cli decompile -m code -i "<game>/r6/cache/final.redscripts" -o dist/vanilla/<2.31|2.5|2.51>.swift
Without them the names in tests/creator_callbacks.json are used: what the last run with the scripts found (--write renews it).

Starting at the appearance menu, every script class of its widgets is followed (parents, children, fields, casts, and everything else
the creator's folder names), and every handler they register for a press, repeat or release is read:
  release  the key is marked as handled before any widget hears of it. A handler is safe if it only acts on mouse actions, looks at
           IsHandled itself, or is wrapped by the mod with CCUI_IsHeldBack;
  press, repeat   nothing marks these. Safe if mouse only, or wrapped with CCUI_IsTypingKey.
Fails on each handler that is none of these, and when a wrap names a handler the game doesn't have. LEFT_ALONE: known and harmless.
"""
import json, os, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MOD = ROOT / "src/r6/scripts/CPUIImprovements/CharacterCreator"
GAME = pathlib.Path(os.environ.get("CCUI_VANILLA", ROOT / "dist/vanilla"))
LIST = pathlib.Path(__file__).with_name("creator_callbacks.json")
VERSIONS = ["2.31", "2.5", "2.51"]
START = "characterCreationBodyMorphMenu"
CREATOR = re.compile(r"^(characterCreationBodyMorph|characterCreationVoiceOver|characterCreationNavigation|CharacterCreation(TopBar|Persistant|BodyMorph)|"
                     r"gameuiCharacterRandomization|RandomizationLock|PunkScore|inkCharacterCreationPuppetPreview)")
MOUSE = {"mouse_left", "mouse_right", "mouse_wheel", "pan", "jcms_left_click"}       # never sent by a keyboard key
LEFT_ALONE = {"inkSliderController.OnPress": "only lights the scrollbar's handle until the key is up; the class serves every slider of the game"}
REGISTER = re.compile(r'RegisterTo(?:Global(?:Input)?)?Callback\((?:[^;]*?, )?n"(On(?:Pre|Post)?(?:On)?(?:Release|Press|Repeat|Hold|ButtonClick|Click))", this, n"(\w+)"\)')

def classes(text):
    """{name: (parent, body)} of a decompiled bundle"""
    out = {}
    for m in re.finditer(r"^(?:public |private |protected |abstract |final |native |importonly )*class (\w+)(?: extends (\w+))? \{(.*?)^\}", text, re.S | re.M):
        out[m[1]] = (m[2], m[3])
    return out

def methods(body):
    return {m[1]: m[0] for m in re.finditer(r"^  (?:[\w ]*?)func (\w+)\([^\n]*\{\n.*?^  \}", body, re.S | re.M)}

def parents(all_, c):
    out = []
    while c in all_: c = all_[c][0]; out.append(c)
    return out

def reach(all_):
    """the appearance menu's classes: from START over parents, fields and casts, as long as they are widgets' controllers"""
    def is_ui(c):
        while c:
            if re.match(r"ink\w*(Controller|Logic)|inkLogicController|gameui\w*Controller$", c): return True
            c = all_.get(c, (None,))[0]
        return False
    seen, todo = set(), [START] + [c for c in all_ if CREATOR.match(c)]
    while todo:
        c = todo.pop()
        if c in seen or c not in all_ or not is_ui(c): continue
        seen.add(c); parent, body = all_[c]
        todo += [parent] + re.findall(r"(?:w?ref<|as |new )(\w+)", body)
    return seen - set(parents(all_, START))      # its parent's handlers run only where the menu has none of its own

def scan(text):
    """{"Class.Handler release|early|down": what makes it safe, or "" }"""
    all_ = classes(text); out = {}
    for c in sorted(reach(all_)):
        chain, k = [], c
        while k in all_: chain.append(k); k = all_[k][0]
        for owner in chain:
            for event, handler in REGISTER.findall(all_[owner][1]):
                # the handler that runs: the lowest class of the chain that has it
                at = next((k for k in chain if handler in methods(all_[k][1])), None)
                if at is None: continue      # the game names a handler it doesn't have
                body = methods(all_[at][1])[handler]; acts = set(re.findall(r'IsAction\(n"(\w+)"\)', body))
                kind = "down" if re.search("Press|Repeat|Hold", event) else "early" if "Pre" in event else "release"
                safe = "mouse only" if acts and acts <= MOUSE else ""
                if not safe and kind == "release" and re.search(r"\b\w+\.IsHandled\(\)", body): safe = "asks IsHandled"
                out[f"{at}.{handler} {kind}"] = safe or LEFT_ALONE.get(f"{at}.{handler}", "")
    return out

def wraps():
    """{"Class.Handler": guard} of the mod"""
    out = {}
    for f in sorted(MOD.glob("*.reds")):
        code = re.sub(r"//.*", "", f.read_text(encoding="utf-8"))
        for cls, func, arg, first in re.findall(r"@wrapMethod\((\w+)\)\s+protected cb func (\w+)\((\w+): ref<inkPointerEvent>\) -> Bool \{\s+if (.*?)\{\s+return false;", code, re.S):
            g = "release" if first.startswith(f"CCUI_IsHeldBack({arg})") else "down" if first.startswith("CCUI_IsTypingKey()") else ""
            if g: out[f"{cls}.{func}"] = g
    return out

def check(found, guards):
    bad = []
    for v, handlers in found.items():
        for h, safe in handlers.items():
            name, kind = h.split(" ")
            if not safe and guards.get(name) != kind: bad.append(f"{v}: {name} ({kind}) acts on a typed key and nothing stops it")
        names = {h.split(" ")[0] for h in handlers}
        bad += [f"{v}: the game has no handler {g}" for g in guards if g not in names]
    return bad

if __name__ == "__main__":
    have = [v for v in VERSIONS if (GAME / f"{v}.swift").exists()]
    saved = json.loads(LIST.read_text()) if LIST.exists() else {}
    found = {v: scan((GAME / f"{v}.swift").read_text(encoding="utf-8", errors="replace")) for v in have}
    if "--write" in sys.argv: LIST.write_text(json.dumps(found, indent=1, sort_keys=True) + "\n"); saved = json.loads(LIST.read_text())
    for v in VERSIONS:
        print(f"{v}: {'read from the game' if v in have else 'from the saved list'}, {len(found.get(v) or saved.get(v, {}))} handlers")
    bad = [f"{v}: not the saved list any more, run with --write" for v in have if found[v] != saved.get(v)]
    found = {**saved, **found}; bad += [f"{v}: no scripts and no saved list" for v in VERSIONS if not found.get(v)]
    guards = wraps()
    if "--show" in sys.argv:
        for h in sorted({h for d in found.values() for h in d}):
            print(f"  {h:75} {'/'.join(v for v in found if h in found[v]):14} {next(d[h] for d in found.values() if h in d) or 'guard: ' + guards.get(h.split(' ')[0], 'NONE')}")
    bad += check(found, guards)
    # each guard taken away has to be noticed
    bad += [f"without {g} nothing would be noticed" for g in guards if not check(found, {k: x for k, x in guards.items() if k != g})]
    for b in bad: print("FAIL:", b)
    print("RESULT:", "FAIL" if bad else "PASS")
