"""Test for the keys while a search box is in use (SearchFocus.reds: Swallow, OnEarlyRelease,
OnKey, Leave, MouseDown; PadNav.reds: LastPressIsKey; MenuHooks.reds: OnButtonRelease), for both boxes: the
bar above the options list and the box in the grids.

One press reaches the mod as the raw key (only while the box has the focus) and as one release
event per action it is mapped to. A release event goes to the early callback first, then to
the widget under the pointer, then to the menu. The order of one press' events isn't ours to rely
on, so every order is tried. The rules, for every place of the pointer:
  - letters (R F A D among them) and Enter do nothing but type, or leave the box;
  - Enter leaves the box, also when it arrives as a click on what is under the pointer;
  - Esc leaves the box and keeps the text; the next Esc is the grid's, or the game's own;
  - a mouse click elsewhere leaves the box and still acts, a click on the box doesn't leave it;
  - the release of a mouse button is never held back (V's rotation would hang);
  - Q / E don't turn V while the box is in use, and do again after it, whichever way it was left;
  - a letter that finds the focus stolen is still kept from the menu.
Whether the game skips the widget under the pointer once the early callback has handled an event
isn't documented (tests/ingame asks it), so everything is run both ways:
  - it skips them: the rules hold without KeyGuard.reds, and nothing changes with it;
  - it doesn't: the rules hold with KeyGuard.reds and not without it.
In both, the guard never stops a mouse click, nor F while no box is in use. Mutations must be caught.
"""
import itertools, pathlib, re
import creator_callbacks_test

# keeper: a button that keeps its click for itself (the minimize box; the tiles of a grid).
GUARD = pathlib.Path(__file__).resolve().parent.parent / "src/r6/scripts/CPUIImprovements/CharacterCreator"
PLACES = ["box", "row_next", "randomize", "next", "lock", "keeper", "nothing"]
# The game's handler behind a place: the guard stops a key there only if the mod wraps that one (creator_callbacks_test.py has all of them).
HANDLER = {"row_next": "characterCreationBodyMorphOption.OnNext", "randomize": "characterCreationBodyMorphMenu.OnRandomize",
           "next": "characterCreationBodyMorphMenu.OnRelease", "lock": "gameuiCharacterRandomizationController.OnLockSwitched"}
WRAPPED = creator_callbacks_test.wraps()
KEYS = {"R": ["character_preview_randomize"], "F": ["click", "one_click_confirm"], "A": ["option_switch_prev"],
        "D": ["option_switch_next"], "H": [], "Enter": ["click", "UI_Apply"], "Esc": ["back", "UI_Cancel"]}

class Menu:
    def __init__(self, kind, mutation=None, skips=True, guard=True):
        self.kind, self.mutation = kind, mutation
        self.skips, self.guard = skips, guard   # the game skips handled events; KeyGuard.reds is there
        self.guarded = 0                    # events the guard itself had to stop
        self.grid_open = kind == "grid"
        self.focused = self.typing = self.keep = False
        self.queued = []
        self.text = ""
        self.by_key = False
        self.acted = []                     # what happened outside the box
        self.preview_off = False

    def hold_preview(self, on):
        self.preview_off = on and self.mutation != "preview_free"

    def enter(self):
        self.focused = self.typing = self.keep = True
        self.hold_preview(True)

    def leave(self):
        self.keep = self.typing = self.focused = False
        if self.mutation != "preview_stuck":
            self.hold_preview(False)

    def steal(self):
        self.focused = False
        if self.keep:
            self.queued.append("restore")

    def restore(self):
        if not self.keep:
            return False
        self.focused = True
        return True

    def swallow(self, action, place):
        if not self.typing:
            return False
        if action == "click":
            if self.by_key and self.mutation != "key_clicks":
                return True
            if place != "box":
                self.leave()
            return False
        if action == "back":
            self.leave()
            return True
        if not self.focused:
            if self.mutation != "no_key_restore" and self.restore():
                return True
            self.typing = False
            return False
        return True

    def raw(self, key):
        if not self.focused:
            return
        if len(key) == 1:
            self.text += key
        elif key == "Enter":
            if self.mutation == "enter_at_once":
                self.leave()
            else:
                self.queued.append("leave")

    def release(self, action, place):
        early = self.by_key and action != "mouse_left"
        if self.mutation == "early_mouse":
            early = True
        if self.mutation == "no_early":
            early = False
        handled = early and self.swallow(action, place)
        if handled and self.skips:
            return
        if self.held_back(handled, place):
            self.guarded += 1
            return
        # Vanilla's A / D shortcuts look for a handled event themselves.
        if not (handled and action.startswith("option_switch")) and self.under_pointer(action, place) or handled:
            return
        if self.swallow(action, place):     # the menu's OnButtonRelease
            return
        if action == "back":
            if self.grid_open:
                self.leave()
                self.grid_open = False
                self.acted.append("grid closed")
            else:
                self.acted.append("asks to leave")
        elif action in ("character_preview_randomize", "one_click_confirm") and not self.grid_open:
            self.acted.append(action)

    def held_back(self, handled, place):
        if self.mutation == "guard_every_key":
            return self.by_key
        return self.guard and handled and self.by_key and WRAPPED.get(HANDLER.get(place), "release" if place not in HANDLER else "") == "release"

    def under_pointer(self, action, place):
        if place == "box" and action == "click":
            self.enter()
            return True
        if place == "row_next" and action in ("click", "option_switch_prev", "option_switch_next"):
            self.acted.append("row " + action)
        if place == "randomize" and action in ("click", "character_preview_randomize"):
            self.acted.append("randomize")
        if place == "next" and action == "click":      # the menu itself hears of the click on NEXT
            self.acted.append("page finished")
        if place == "lock" and action == "click":      # a lock of the randomizer's settings
            self.acted.append("lock switched")
        if place == "keeper" and action == "click":
            self.acted.append("minimized")
            return True
        if place == "nothing" and action == "mouse_left":
            self.acted.append("pan released")
        return False

    def frame(self):
        for what in self.queued:
            if what == "leave":
                if self.typing:
                    self.leave()
            else:
                self.restore()
        self.queued = []

    def press(self, key, place, order):
        self.by_key = True
        for event in order:
            self.raw(key) if event == "raw" else self.release(event, place)
        self.frame()

    def mouse(self, place, order):
        self.by_key = False
        if place != "box" and self.typing:  # the button goes down (MouseDown)
            if self.kind == "bar" and self.mutation != "no_press_leave":
                self.leave()
            else:
                self.hold_preview(False)
        for action in order:
            self.release(action, place)
        self.frame()

def orders(key):
    return itertools.permutations(["raw"] + KEYS[key])

def run(mutation=None, skips=True, guard=True):
    Menu = lambda kind, m: globals()["Menu"](kind, m, skips, guard)
    for kind, place in itertools.product(["bar", "grid"], PLACES):
        for key in KEYS:
            for order in orders(key):
                for stolen in (False, True):
                    m = Menu(kind, mutation)
                    m.enter()
                    m.text = "HA"
                    if stolen:
                        m.steal()
                    m.press(key, place, order)
                    where = (kind, place, key, order, "stolen" if stolen else "")
                    if m.acted:
                        return where + (m.acted,)
                    left = key == "Esc" or key == "Enter" and not (stolen and m.typing)
                    if m.typing == left or m.focused == left or m.preview_off == left:
                        return where + ("typing", m.typing, "focus", m.focused, "preview off", m.preview_off)
                    if len(key) == 1 and not stolen and m.text != "HA" + key:
                        return where + ("text", m.text)
                    if left and m.text != "HA":
                        return where + ("text", m.text)
                    if key == "Esc":
                        for order2 in orders("Esc"):
                            n = Menu(kind, mutation)
                            n.enter()
                            n.press("Esc", place, order)
                            n.press("Esc", place, order2)
                            if n.acted != [{"bar": "asks to leave", "grid": "grid closed"}[kind]]:
                                return where + ("second Esc", n.acted)
        for order in itertools.permutations(["click", "mouse_left"]):
            m = Menu(kind, mutation)
            m.enter()
            m.mouse(place, order)
            if m.guarded:
                return (kind, place, "the guard stopped a click")
            if place == "box" and not (m.typing and m.focused and m.preview_off):
                return (kind, "a click on the box left it")
            if place == "keeper" and kind == "grid":
                continue                    # a pick on a tile leaves the box in use, as before
            if place != "box" and (m.typing or m.focused or m.preview_off):
                return (kind, place, "a click elsewhere didn't leave the box")
            if place == "row_next" and "row click" not in m.acted:
                return (kind, "the click that left the box was lost")
            if place in ("next", "lock") and not {"page finished", "lock switched"} & set(m.acted):
                return (kind, place, "a mouse click no longer works")
            if place == "nothing" and "pan released" not in m.acted:
                return (kind, "a mouse button's release was held back")
            m.press("R", "nothing", ["raw", "character_preview_randomize"])
            if place != "box" and kind == "bar" and "character_preview_randomize" not in m.acted:
                return (kind, "R doesn't work again after the box")
        n = Menu(kind, mutation)
        n.press("F", "row_next", ["click"])
        if "row click" not in n.acted:
            return (kind, "F no longer presses the arrow under the pointer while no box is in use")
    return None

MUTATIONS = ["key_clicks", "enter_at_once", "early_mouse", "no_early", "preview_free", "preview_stuck", "no_key_restore", "no_press_leave",
             "guard_every_key"]

def sources_agree():
    """The mouse exception and Enter's delay are in the source."""
    src = (pathlib.Path(__file__).resolve().parent.parent
           / "src/r6/scripts/CPUIImprovements/CharacterCreator/SearchFocus.reds").read_text(encoding="utf-8")
    code = re.sub(r"//.*", "", src)
    early = re.search(r"func OnEarlyRelease\(.*?\n    }", code, re.S).group(0)
    key = re.search(r"func OnKey\(.*?\n    }", code, re.S).group(0)
    bad = []
    if 'n"mouse_left"' not in early or "LastPressIsKey" not in early:
        bad.append("OnEarlyRelease holds back the mouse")
    if "QueueEvent" not in key or "this.Leave()" in key or "IK_Escape" in key:
        bad.append("OnKey must leave on Enter only, and one event later")
    # Every button that acts on a click asks the guard.
    guard = re.sub(r"//.*", "", (GUARD / "KeyGuard.reds").read_text(encoding="utf-8"))
    if "return e.IsHandled() && CCUIPadInput.LastPressIsKey();" not in guard:
        bad.append("CCUI_IsHeldBack")
    hooks = re.findall(r"@wrapMethod\((\w+)\)\s+protected cb func (\w+)\((\w+): ref<inkPointerEvent>\) -> Bool \{\s+"
                       r"if CCUI_Is(?:HeldBack\(\3\)|TypingKey\(\)) \{\s+return false;\s+\}\s+return wrappedMethod\(\3\);", guard)
    if len(hooks) != guard.count("@wrapMethod") or not hooks:
        bad.append(f"KeyGuard.reds wraps {hooks}")
    for name in ("OptionGridOverlay", "OptionSearch", "RowCollapse", "SelectorGallery"):
        code = re.sub(r"//.*", "", (GUARD / f"{name}.reds").read_text(encoding="utf-8"))
        for func, body in re.findall(r"cb func (\w+)\(e: ref<inkPointerEvent>\) -> Bool \{(.*?)\n    ?\}", code, re.S):
            if 'IsAction(n"click")' in body and "CCUI_IsHeldBack(e)" not in body and func not in ("OnBarRelease", "OnSearchBoxRelease"):
                bad.append(f"{name}.{func} acts on a click without asking the guard")
    return bad

if __name__ == "__main__":
    failure = None
    for skips, guard in ((True, True), (True, False), (False, True)):
        failure = failure or run(skips=skips, guard=guard)
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    if run(skips=False, guard=False) is None: missed.append("no guard in a game that doesn't skip handled events")
    for m in missed: print("FAIL: mutation not caught:", m)
    bad = sources_agree()
    for b in bad: print("FAIL: source out of step with the test:", b)
    print("RESULT:", "PASS" if not failure and not missed and not bad else "FAIL")
