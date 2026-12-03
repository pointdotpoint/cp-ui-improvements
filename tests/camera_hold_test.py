"""Test for the camera hold while a grid is open (MenuHooks.reds: CCUI_OpenFor, CCUI_Close,
CCUI_HoldCamera and the wraps of OnSliderChange, OnColorChange, RefreshList; GridTargets.reds:
CCUI_HoldsCamera).

A Python model of the menu's camera. Vanilla moves the camera to a row's view when that row
changes while the menu isn't busy (also when the game itself updates the row after a pick),
and to the default view after a preset. The rules, over every sequence of events up to a
length: while a grid is open the camera ends every event on the grid's view; with no grid open
the camera is exactly where vanilla alone would have put it; closing the grid moves nothing.
Mutations of the port must be caught. Keep in step with the .reds logic.
"""
import itertools

NONE = "None"

def holds_camera(is_open, slot, mutation=None):
    if mutation == "always":
        return slot != NONE
    if mutation == "ignore_slot":
        return is_open
    return is_open and slot != NONE

class Menu:
    def __init__(self, mutation=None):
        self.mutation = mutation
        self.camera = "UI_Preview"
        self.vanilla = "UI_Preview"     # where vanilla alone would be
        self.open = False
        self.slot = NONE
        self.busy = False

    def request(self, slot):
        self.camera = slot

    def hold(self):
        if holds_camera(self.open, self.slot, self.mutation):
            self.request(self.slot)

    def open_grid(self, slot):
        self.open = True
        self.slot = slot
        self.request(slot)

    def close_grid(self):
        self.open = False
        self.slot = NONE

    def row_changed(self, slot):        # OnSliderChange / OnColorChange, wrapped
        if not self.busy:
            self.request(slot)
            self.vanilla = slot
        if self.mutation != "no_hold_on_change":
            self.hold()

    def refresh_list(self):             # RefreshList, wrapped
        self.request("UI_Preview")
        self.vanilla = "UI_Preview"
        if self.mutation != "no_hold_on_refresh":
            self.hold()

EVENTS = [("open", "UI_Hairs"), ("open", "UI_Nose"), ("close", None),
          ("row", "UI_Hairs"), ("row", "UI_Eyes"), ("row", "UI_HeadPreview"),
          ("refresh", None), ("busy", True), ("busy", False)]

def run(mutation=None):
    for n in range(1, 6):
        for seq in itertools.product(EVENTS, repeat=n):
            m = Menu(mutation)
            for kind, arg in seq:
                before = m.camera
                if kind == "open":
                    m.open_grid(arg)
                    m.vanilla = arg     # vanilla's own row hover would be there too
                elif kind == "close":
                    was_open = m.open
                    m.close_grid()
                    if m.camera != before:
                        return (seq, "closing the grid moved the camera")
                    if was_open:
                        m.vanilla = m.camera
                elif kind == "row":
                    m.row_changed(arg)
                elif kind == "refresh":
                    m.refresh_list()
                elif kind == "busy":
                    m.busy = arg
                if m.open and m.camera != m.slot:
                    return (seq, "camera left the open grid's view")
                if not m.open and kind in ("row", "refresh") and m.camera != m.vanilla:
                    return (seq, "camera differs from vanilla with no grid open")
    if holds_camera(True, NONE, mutation) or holds_camera(False, "UI_Hairs", mutation):
        return ("holds_camera truth table",)
    return None

MUTATIONS = ["always", "ignore_slot", "no_hold_on_change", "no_hold_on_refresh"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
