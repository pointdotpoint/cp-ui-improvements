"""Test for Esc with a grid open (OptionGridOverlay.reds: the OnRelease handlers; SearchFocus.reds:
OnKey, Swallow, Leave; MenuHooks.reds: OnButtonRelease).

One Esc press reaches the mod as several events: the raw key (OnKey, only while the box
has the focus) and one release event per action Esc is mapped to in the creator (UI_Cancel,
cancel, close_popup, ..., and back, once). Each release event goes to the widget under the pointer
first; if that doesn't handle it, the menu gets it. The order isn't ours to rely on, so every
order is tried. The rules checked, for every pointer position and order:
  - not typing: one Esc closes the grid, wherever the pointer is;
  - typing: the first Esc only leaves the box (grid and filter stay), the second closes the grid;
  - the same when something else (another mod, the engine) took the focus just before or
    during the press, and a frame later the box doesn't take it back;
  - the menu never gets a "back" meant for the grid (it would ask to leave the creator);
  - a click on a tile is still handled there, and so are its other keys (R, F).
Versions up to 1.1.1 ("old_*" mutations) must fail. Keep in step with the .reds logic.
"""
import itertools

OTHER = ["UI_Cancel", "close_popup"]        # two stand for all the actions that aren't back
PLACES = ["box", "tile", "star", "button", "backdrop", "panel"]
HANDLING = {"tile", "star", "button", "backdrop"}   # widgets that keep releases for themselves

class Grid:
    def __init__(self, mutation=None):
        self.mutation = mutation
        self.open = True
        self.focused = self.typing = self.keep = self.queued = False
        self.filter = ""
        self.vanilla_back = 0
        self.menu_got = []

    def focus_search(self):
        self.focused = self.typing = self.keep = True

    def set_focus(self, value):
        lost = self.focused and not value
        self.focused = value
        if lost and self.keep and self.open:
            self.queued = True              # OnFocusLost

    def blur_search(self):
        self.keep = False
        self.set_focus(False)

    def restore(self):
        if not (self.keep and self.open):
            return False
        self.focused = True
        return True

    def raw_escape(self):                   # OnKey
        if self.focused and self.mutation == "old_key":
            self.blur_search()

    def swallow(self, action):              # Swallow
        if not self.typing:
            return False
        if action == "back":
            self.blur_search()
            self.typing = False
            return self.mutation != "back_falls_through"
        if not self.focused:
            if self.restore():
                return True
            self.typing = False
            return False
        return True

    def release(self, action, place):
        if place in HANDLING:
            passes = action == "back"
            if self.mutation == "old_" + place:
                passes = False
            if self.mutation == "pass_all":
                passes = True
            if not passes:
                return
        self.menu_got.append(action)
        if self.open:                       # OnButtonRelease
            if self.swallow(action):
                return
            if action == "back":
                self.close()
                return
            if action in ("one_click_confirm", "character_preview_randomize"):
                return
        if action == "back":
            self.vanilla_back += 1

    def close(self):
        self.blur_search()
        self.typing = False
        self.open = False

    def frame(self):
        if self.queued:
            self.queued = False
            self.restore()

def press(g, place, order, steal_at=None):
    for i, event in enumerate(order):
        if steal_at == i:
            g.set_focus(False)
        if event == "raw":
            g.raw_escape()
        else:
            g.release(event, place)
    g.frame()

ORDERS = list(itertools.permutations(["raw", "back"] + OTHER))

def run(mutation=None):
    for place, order in itertools.product(PLACES, ORDERS):
        g = Grid(mutation)
        press(g, place, order)
        if g.open:
            return (place, order, "Esc didn't close the grid")
        if g.vanilla_back:
            return (place, order, "back reached the menu too")
        for place2, steal in itertools.product(PLACES, [None] + list(range(len(order)))):
            g = Grid(mutation)
            g.focus_search()
            g.filter = "fr"
            press(g, place, order, steal)
            where = (place, order, "focus taken at", steal)
            if not g.open:
                return where + ("the Esc that leaves the box closed the grid",)
            if g.typing or g.focused or g.queued or g.filter != "fr":
                return where + ("Esc didn't leave the box cleanly",)
            press(g, place2, order)
            if g.open or g.vanilla_back:
                return where + (place2, "the second Esc didn't just close the grid")
    for place in HANDLING:
        for action in ("click", "one_click_confirm", "character_preview_randomize"):
            g = Grid(mutation)
            g.release(action, place)
            if g.menu_got:
                return (place, action, "reached the menu from under the pointer")
    return None

MUTATIONS = ["old_key", "old_tile", "old_star", "old_button", "old_backdrop",
             "back_falls_through", "pass_all"]

def sources_agree():
    """Every OnRelease handler in the .reds that handles all its events lets "back" through first."""
    import pathlib, re
    folder = pathlib.Path(__file__).resolve().parent.parent / "src/r6/scripts/CPUIImprovements/CharacterCreator"
    src = (folder / "OptionGridOverlay.reds").read_text(encoding="utf-8")
    focus = (folder / "SearchFocus.reds").read_text(encoding="utf-8")
    bad = []
    for m in re.finditer(r"protected cb func (On\w*Release)\(e: ref<inkPointerEvent>\) -> Bool \{\n(.*?)\n    \}", src, re.S):
        name, body = m.groups()
        if name != "OnSearchBoxRelease" and not body.lstrip().startswith("if CCUI_IsBack(e) || CCUI_IsHeldBack(e) {"):
            bad.append(name)
    key = re.search(r"func OnKey\(.*?\n    \}", focus, re.S).group(0)
    if "IK_Escape" in re.sub(r"//.*", "", key):
        bad.append("OnKey acts on Esc")
    return bad

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    bad = sources_agree()
    for b in bad: print("FAIL: source out of step with the test:", b)
    print("RESULT:", "PASS" if not failure and not missed and not bad else "FAIL")
