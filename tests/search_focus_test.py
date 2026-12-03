"""Test for the search box keeping its focus (OptionGridOverlay.reds: FocusSearch, BlurSearch,
OnSearchFocusLost, RestoreSearchFocus, SwallowWhileTyping; CCUI_KeepsSearchFocus).

A Python model of the box and the menu's focus. Something outside the mod may clear the focus
at any time (another mod does it shortly after every mouse release). The rules checked, over
every sequence of player and outside actions up to a length:
  - after the player clicks the box, a letter typed at any later point ends up in the box or,
    at worst, is the one key that finds the focus gone, after which the box has it again;
    two letters with nothing between them never both miss;
  - once a frame has passed after an outside blur, the box has the focus again;
  - after the player leaves the box (Esc, Enter, a click elsewhere, closing the grid), or the grid is hidden, it never
    takes the focus back, and letters go to the menu again;
  - a key swallowed for the box never reaches the menu (R would randomize, F confirm).
Mutations of the port must be caught. Keep in step with the .reds logic.
"""
import itertools

def keeps_focus(keep, is_open, mutation=None):
    if mutation == "ignore_open":
        return keep
    return keep and is_open

class Box:
    def __init__(self, mutation=None):
        self.mutation = mutation
        self.open = True
        self.focused = False        # the menu's focus is on the box
        self.typing = False         # m_typing
        self.keep = False           # m_keepSearchFocus
        self.queued = False         # a CCUISearchRefocusEvent waits for the next frame
        self.text = ""
        self.menu_keys = 0          # letters the menu acted on

    # -- the mod --
    def focus_search(self):
        self.focused = True
        self.typing = True
        self.keep = True

    def blur_search(self):
        if self.mutation != "blur_keeps":
            self.keep = False
        if self.focused:
            self.set_focus(False)

    def set_focus(self, value):
        lost = self.focused and not value
        self.focused = value
        if lost:
            self.on_focus_lost()

    def on_focus_lost(self):
        if self.mutation == "no_requeue":
            return
        if keeps_focus(self.keep, self.open, self.mutation):
            self.queued = True

    def restore(self):
        if not keeps_focus(self.keep, self.open, self.mutation):
            return False
        self.focused = True
        return True

    def swallow_key(self):          # SwallowWhileTyping for a letter; True = menu must not act
        if not self.typing:
            return False
        if not self.focused:
            if self.mutation != "no_key_restore" and self.restore():
                return True
            self.typing = False
            return False
        return True

    # -- what happens --
    def act(self, what):
        if what == "click_box":
            if self.open:
                self.focus_search()
        elif what == "letter":
            if not self.open:
                return
            if self.focused:
                self.text += "x"
            if not self.swallow_key():
                self.menu_keys += 1
        elif what == "leave":       # Esc, Enter or a click elsewhere
            self.blur_search()
            self.typing = False
        elif what == "close":
            self.blur_search()
            self.typing = False
            self.open = False
        elif what == "outside_blur":
            self.set_focus(False)
        elif what == "hide":        # the grid is hidden without its Close (the menu goes away)
            self.open = False
            self.set_focus(False)
        elif what == "frame":
            if self.queued:
                self.queued = False
                self.restore()

ACTIONS = ["click_box", "letter", "leave", "close", "outside_blur", "hide", "frame"]

def run(mutation=None):
    for n in range(1, 7):
        for seq in itertools.product(ACTIONS, repeat=n):
            b = Box(mutation)
            in_box = False          # the player is in the box by their own actions
            missed_last = False
            blurred = False         # an outside blur happened since the last frame, in the box
            for what in seq:
                text, keys = b.text, b.menu_keys
                b.act(what)
                if what == "click_box" and b.open:
                    in_box = True
                elif what in ("leave", "close", "hide"):
                    in_box = False
                if not b.open:
                    in_box = False
                if what == "letter" and b.open:
                    if in_box:
                        if b.menu_keys != keys:
                            return (seq, "a key for the box reached the menu")
                        missed = b.text == text
                        if missed and missed_last:
                            return (seq, "two letters in a row missed the box")
                        if not b.focused:
                            return (seq, "box without focus after a letter")
                        missed_last = missed
                    else:
                        if b.text != text:
                            return (seq, "typed into a box the player left")
                        if b.menu_keys != keys + 1:
                            return (seq, "the menu lost a key after the player left the box")
                else:
                    missed_last = False
                if what == "outside_blur":
                    blurred = True
                elif what == "frame":
                    if blurred and in_box and not b.focused:
                        return (seq, "no focus a frame after an outside blur")
                    blurred = False
                elif what == "click_box":
                    blurred = False
                if not in_box and b.focused:
                    return (seq, "the box has the focus after the player left it")
    return None

MUTATIONS = ["ignore_open", "blur_keeps", "no_requeue", "no_key_restore"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
