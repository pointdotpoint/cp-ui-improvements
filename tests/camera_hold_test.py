"""Test for the camera hold while a grid is open (MenuHooks.reds: CCUI_OpenFor, CCUI_Close,
CCUI_Apply, CCUI_HoldCamera, CCUI_CameraReported, OnCCUICameraHold and the wraps of
OnSliderChange, OnColorChange, RefreshList, OnHoverOverOption and the preview's
OnSetCameraSetupEvent; GridTargets.reds: CCUI_HoldsCamera, CCUI_IsStrayCamera,
CCUI_CorrectsCamera, CCUI_MaxCameraFixes).

A Python model of the menu's camera. Vanilla moves the camera to a row's view when that row
changes while the menu isn't busy (also when the game itself updates a row after a pick, and
then it marks the menu busy), to a hovered row's view, and to the default view after a preset.
Something outside the menu's handlers can move it too (the game, a delayed request, another
mod); the creator's preview reports every view it goes to.

The rules, over every sequence of events up to a length:
- busy state and applied changes are always exactly vanilla's (the skip changes only the camera);
- while a grid is open no handler the mod controls asks for another view, except the default
  view a list refresh asks for first (vanilla's, can't be skipped), and every handler ends on the
  grid's view;
- after an outside move, the next frame puts the camera back on the grid's view, unless more
  than CCUI_MaxCameraFixes() such moves came since the grid opened or the last pick;
- with no grid open the camera is exactly where vanilla alone would have put it, and closing the
  grid moves nothing.
Mutations of the port must be caught. Keep in step with the .reds logic.
"""
import itertools

NONE = "None"
DEFAULT = "UI_Preview"
MAX_FIXES = 3

def holds_camera(is_open, slot, mutation=None):
    if mutation == "always":
        return slot != NONE
    if mutation == "ignore_slot":
        return is_open
    return is_open and slot != NONE

def is_stray(is_open, held, slot, mutation=None):
    if mutation == "stray_unnamed":
        return holds_camera(is_open, held, mutation) and slot != held
    return holds_camera(is_open, held, mutation) and slot != NONE and slot != held

def corrects(is_open, held, slot, fixes, mutation=None):
    if mutation == "no_cap":
        return is_stray(is_open, held, slot, mutation)
    return is_stray(is_open, held, slot, mutation) and fixes < MAX_FIXES

class Menu:
    def __init__(self, mutation=None):
        self.mutation = mutation
        self.camera = DEFAULT
        self.vanilla = DEFAULT          # where vanilla alone would be
        self.open = False
        self.held = NONE
        self.now = NONE                 # last view the preview reported
        self.fixes = 0
        self.queued = False
        self.busy = False
        self.vanilla_busy = False
        self.applied = 0
        self.vanilla_applied = 0
        self.left_view = False          # a controlled handler asked for another view while open
        self.strays = 0                 # outside moves away from the grid since open / last pick

    # The game's camera: a request moves it, and the preview reports each view it goes to.
    def request(self, slot, controlled=True):
        if controlled and self.open and slot != self.held:
            self.left_view = True
        if slot != self.camera:
            self.camera = slot
            self.report(slot)

    def report(self, slot):             # CCUI_CameraReported: one queued event at a time
        self.now = slot
        if self.mutation == "no_queue":
            return
        if is_stray(self.open, self.held, slot, self.mutation):
            self.queued = True

    def frame(self):                    # OnCCUICameraHold, if queued
        if not self.queued:
            return
        self.queued = False
        if corrects(self.open, self.held, self.now, self.fixes, self.mutation):
            self.fixes += 1
            self.request(self.held)

    def hold(self):                     # CCUI_HoldCamera
        if holds_camera(self.open, self.held, self.mutation):
            self.request(self.held)

    def open_grid(self, slot):          # CCUI_OpenFor
        self.open = True
        self.held = slot
        self.fixes = 0
        self.strays = 0
        self.request(slot)

    def close_grid(self):               # CCUI_Close
        self.open = False
        self.held = NONE

    def pick(self):                     # CCUI_Apply: a new pick, through the grid's own row
        if self.mutation != "no_reset_on_pick":
            self.fixes = 0
        self.strays = 0
        self.slider(self.held)

    def slider(self, slot):             # OnSliderChange, wrapped
        run_vanilla = True
        if self.open and not self.busy and is_stray(True, self.held, slot, self.mutation):
            if self.mutation == "skip_without_busy":
                run_vanilla = False
            elif self.mutation != "no_skip":
                self.busy = True
        if run_vanilla:
            if not self.busy:
                self.request(slot)
                self.busy = True
            self.applied += 1
        if self.mutation != "no_hold_on_change":
            self.hold()
        # vanilla alone
        if not self.vanilla_busy:
            self.vanilla = slot
            self.vanilla_busy = True
        self.vanilla_applied += 1

    def refresh_list(self):             # RefreshList, wrapped: vanilla asks for the default first
        self.request(DEFAULT, controlled=False)
        self.vanilla = DEFAULT
        if self.mutation != "no_hold_on_refresh":
            self.hold()

    def hover(self, slot):              # OnHoverOverOption, wrapped
        if not self.open or self.mutation == "hover_passes":
            self.request(slot)
        self.vanilla = slot

    def outside(self, slot):            # the camera moved without the menu's handlers
        if self.open and slot != self.held:
            self.strays += 1
        self.request(slot, controlled=False)
        self.vanilla = slot

    def appearance_applied(self):       # OnAppearanceAppliedEvent
        self.busy = False
        self.vanilla_busy = False

EVENTS = [("open", "UI_Hairs"), ("open", "UI_Nose"), ("close", None), ("pick", None),
          ("row", "UI_Hairs"), ("row", "UI_Eyes"), ("refresh", None), ("hover", "UI_Eyes"),
          ("outside", DEFAULT), ("outside", "UI_Hairs"), ("frame", None), ("applied", None)]

def step(m, kind, arg):
    """Applies one event; returns a failure text or None."""
    before = m.camera
    was_open = m.open
    if kind == "open":
        m.open_grid(arg)
        m.vanilla = arg                 # vanilla's own row hover would be there too
    elif kind == "close":
        m.close_grid()
        if m.camera != before:
            return "closing the grid moved the camera"
        if was_open:
            m.vanilla = m.camera
    elif kind == "pick":
        if not m.open:
            return None
        m.pick()
    elif kind == "row":
        m.slider(arg)
    elif kind == "refresh":
        m.refresh_list()
    elif kind == "hover":
        m.hover(arg)
    elif kind == "outside":
        m.outside(arg)
    elif kind == "frame":
        m.frame()
    elif kind == "applied":
        m.appearance_applied()
    if m.busy != m.vanilla_busy or m.applied != m.vanilla_applied:
        return "busy state or applied changes differ from vanilla"
    if m.left_view:
        return "a handler asked for another view with the grid open"
    if m.fixes > MAX_FIXES:
        return "put the camera back more often than the limit"
    if m.open and kind in ("open", "pick", "row", "refresh") and m.camera != m.held:
        return "camera left the open grid's view"
    if was_open and m.open and kind == "hover" and m.camera != before:
        return "a row hover under the grid moved the camera"
    if m.open and kind == "frame" and m.camera != m.held and m.strays <= MAX_FIXES:
        return "an outside move wasn't put right on the next frame"
    if not m.open and kind in ("row", "refresh", "hover", "outside", "frame") and m.camera != m.vanilla:
        return "camera differs from vanilla with no grid open"
    return None

# Longer runs the exhaustive search doesn't reach: something that keeps moving the camera.
SCENARIOS = [
    [("open", "UI_Hairs")] + [("outside", DEFAULT), ("frame", None)] * 5,
    [("open", "UI_Hairs")] + [("outside", DEFAULT), ("frame", None)] * 3 + [("pick", None), ("outside", DEFAULT), ("frame", None)],
    [("open", "UI_Hairs"), ("outside", DEFAULT), ("close", None), ("frame", None)],
]

def run(mutation=None):
    for seq in SCENARIOS:
        m = Menu(mutation)
        for kind, arg in seq:
            failure = step(m, kind, arg)
            if failure:
                return (seq, failure)
    for n in range(1, 6):
        for seq in itertools.product(EVENTS, repeat=n):
            m = Menu(mutation)
            for kind, arg in seq:
                failure = step(m, kind, arg)
                if failure:
                    return (seq, failure)
    # GridTargets.reds truth tables.
    if holds_camera(True, NONE, mutation) or holds_camera(False, "UI_Hairs", mutation):
        return ("holds_camera truth table",)
    if is_stray(True, "UI_Hairs", NONE, mutation) or is_stray(True, "UI_Hairs", "UI_Hairs", mutation) \
            or not is_stray(True, "UI_Hairs", DEFAULT, mutation) or is_stray(False, "UI_Hairs", DEFAULT, mutation):
        return ("is_stray truth table",)
    if not corrects(True, "UI_Hairs", DEFAULT, MAX_FIXES - 1, mutation) \
            or corrects(True, "UI_Hairs", DEFAULT, MAX_FIXES, mutation):
        return ("corrects truth table",)
    return None

MUTATIONS = ["always", "ignore_slot", "no_hold_on_change", "no_hold_on_refresh", "no_skip",
             "skip_without_busy", "hover_passes", "no_queue", "no_cap", "no_reset_on_pick",
             "stray_unnamed"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
