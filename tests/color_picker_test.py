"""V can be turned again after a color picker, whichever way it was opened (OptionSearch.reds: OnColorPickerTriggered).

The game switches its menu's input off while the picker comes up, and on again when it is up; it never tells V's preview. The bar has the
preview's input off while the player types, and gives it back as the menu's is at that moment (SearchFocus.reds: CCUI_HoldPreviewInput).
So the bar must be left before the game opens the picker. The mouse leaves it with its press; the controller's A doesn't.
The order of the steps is read from the source.
"""
import pathlib, re
MOD = pathlib.Path(__file__).resolve().parent.parent / "src/r6/scripts/CPUIImprovements/CharacterCreator"
code = lambda f: re.sub(r"//.*", "", (MOD / f).read_text(encoding="utf-8"))
body = re.search(r"func OnColorPickerTriggered\(.*?\n}", code("OptionSearch.reds"), re.S)[0]
STEPS = {"Focus().Leave()": "leave", "wrappedMethod(widget)": "game", ".SetVisible(false)": "hide"}
order = [STEPS[m] for m in re.findall("|".join(map(re.escape, STEPS)), body)]

class Menu:
    def __init__(s, typing): s.typing = s.held = s.preview_off = typing; s.input_off = s.picker = False
    def leave(s):
        s.typing = False
        if s.held: s.held = False; s.preview_off = s.input_off      # SetInputDisabled(hold || m_inputDisabled)
    def game(s): s.picker = s.input_off = True
    def hide(s):
        if s.picker: s.leave()
    def run(s, by, steps):
        if by == "mouse": s.leave()                                  # the press, before any click
        for x in steps: getattr(s, x)()
        s.input_off = False                                          # the picker is up (OnPanelIntroAnimFinished)
        return s

def check(steps):
    for by in ("mouse", "pad"):
        for typing in (True, False):
            m = Menu(typing).run(by, steps)
            if not m.picker: return f"{by}: no picker"
            if m.typing: return f"{by}: still typing while the picker is up"
            if m.preview_off: return f"{by}, {'typing' if typing else 'not typing'}: V can't be turned any more"

bad = []
if "preview.SetInputDisabled(hold || this.m_inputDisabled);" not in code("SearchFocus.reds"): bad.append("CCUI_HoldPreviewInput isn't what this test models")
if r := check(order): bad.append(f"{r} (order in the source: {', '.join(order)})")
for wrong in (["game", "hide"], ["game", "leave", "hide"], ["leave", "hide"], ["game"]):
    if not check(wrong): bad.append(f"mistake not noticed: {wrong}")
for b in bad: print("FAIL:", b)
print("RESULT:", "FAIL" if bad else "PASS")
