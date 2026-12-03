"""Test for CCUI_CanSelect, CCUI_CurrentIndex (GridTargets.reds) and the grid pick flow built
on them (CCUI_Apply in MenuHooks.reds, CCUI_Select in SelectorGallery.reds), bug #1148379.

Python ports, plus a small model of a vanilla Selector row and of the game: the row holds the
index that the list shows and that the arrows step from; the game holds the applied index and
may or may not report a change back to the row. After any sequence of grid picks and arrow
steps, with and without the report, the row, the game and the grid's highlight must agree, and
an arrow step after a pick must land next to the picked entry. The game may also answer a pick
with another entry (it refuses one and reports entry 0): row, game and grid then agree on that. A pick outside the row's entries
changes nothing. Mutations of the port must be caught, one of them the 1.1.0 behavior (only the
game is told). Keep in step with the .reds logic.
"""
import itertools

def can_select(index, count, mutation=None):
    if mutation == "single_entry":
        return 0 <= index < count
    if mutation == "upper_bound":
        return count > 1 and 0 <= index <= count
    return count > 1 and 0 <= index < count

def current_index(row_index, option_index, count, mutation=None):
    if mutation == "option_first":
        row_index, option_index = option_index, row_index
    if 0 <= row_index < count:
        return row_index
    if mutation == "row_only":
        return -1
    if 0 <= option_index < count:
        return option_index
    return -1

class Model:
    """One row and the game behind it."""
    def __init__(self, count, start, reports, has_row=True, refused=None):
        self.count = count
        self.refused = refused          # an entry the game answers with entry 0 (needs reports)
        self.reports = reports          # the game reports changes back to the row
        self.has_row = has_row          # the grid knows its row
        self.row = start if count > 1 else -1   # m_currSelectorIndex
        self.option = start             # option.currIndex as the mod sees it
        self.game = start               # what the character shows
        self.applies = 0

    def game_apply(self, index):
        self.applies += 1
        if index == self.refused:
            index = 0
        self.game = index
        if self.reports:                # OnOptionUpdated -> UpdateOption -> SetOption
            self.option = index
            if self.count > 1:
                self.row = index

    def row_set(self, index):           # vanilla SetSelected*: wraps, sets, OnSliderChange
        if self.count <= 1:
            self.row = -1
            return
        index = self.count - 1 if index < 0 else 0 if index >= self.count else index
        if self.row != index:
            self.row = index
            self.game_apply(index)

    def arrow(self, step):
        self.row_set(self.row + step)

    def grid_current(self, mutation=None):
        row = self.row if self.has_row else -1
        return current_index(row, self.option, self.count, mutation)

    def pick(self, index, mutation=None):   # CCUI_Apply
        if index == self.grid_current(mutation) or not can_select(index, self.count, mutation):
            return
        if self.has_row and mutation != "game_only" and can_select(index, self.count, mutation):
            self.row_set(index)             # CCUI_Select
        else:
            self.game_apply(index)

def check_unit():
    for count in range(0, 6):
        for index in range(-2, 8):
            if can_select(index, count) != (count > 1 and 0 <= index < count):
                return ("can_select", index, count)
        for row, option in itertools.product(range(-2, 8), repeat=2):
            got = current_index(row, option, count)
            want = row if 0 <= row < count else option if 0 <= option < count else -1
            if got != want:
                return ("current_index", row, option, count)
    return None

def run(mutation=None):
    if mutation is None:
        problem = check_unit()
        if problem:
            return problem
    steps = [("pick", i) for i in range(-1, 6)] + [("arrow", -1), ("arrow", 1)]
    for count in (1, 2, 3, 5):
        cases = [(r, h, None) for r, h in itertools.product((True, False), repeat=2)]
        if count > 2:
            cases += [(True, h, count - 1) for h in (True, False)]
        for reports, has_row, refused in cases:
            for seq in itertools.product(steps, repeat=2):
                m = Model(count, 0, reports, has_row, refused)
                for kind, arg in seq:
                    before = (m.row, m.game, m.applies)
                    if kind == "arrow":
                        m.arrow(arg)
                        continue
                    try:
                        m.pick(arg, mutation)
                    except Exception as e:      # a mutation may index outside the model
                        return (count, reports, has_row, seq, repr(e))
                    valid = count > 1 and 0 <= arg < count
                    picked = arg
                    if valid and arg == refused:
                        arg = 0                 # what the game reported instead
                    if not valid and (m.row, m.game, m.applies) != before:
                        return (count, reports, has_row, seq, "invalid pick changed something")
                    # Without a row and without reports the grid can't know what's applied (a
                    # repeat of the option's stale index is skipped); every other case applies.
                    if valid and (has_row or reports) and m.game != arg:
                        return (count, reports, has_row, seq, "pick not applied")
                    if valid and has_row and m.row != arg:
                        return (count, reports, has_row, seq, "row does not show the pick")
                    if valid and has_row and m.grid_current(mutation) != arg:
                        return (count, reports, has_row, seq, "grid highlight not on the pick")
                    if valid and has_row:
                        probe = Model(count, 0, reports, has_row, refused)
                        probe.__dict__.update(m.__dict__)
                        probe.arrow(1)
                        want = (arg + 1) % count
                        if want == refused:
                            want = 0
                        if probe.row != want or probe.game != probe.row:
                            return (count, reports, has_row, seq, "arrow does not step from the pick")
                if has_row and count > 1 and (m.row != m.game or m.grid_current(mutation) != m.game):
                    return (count, reports, has_row, seq, "row and game disagree")
    # Without a row the grid falls back to the option's index; with one, the row wins.
    if current_index(-1, 2, 5, mutation) != 2 or current_index(3, 2, 5, mutation) != 3:
        return ("current_index fallback",)
    if can_select(0, 1, mutation) or can_select(5, 5, mutation):
        return ("can_select bounds",)
    return None

MUTATIONS = ["game_only", "single_entry", "upper_bound", "option_first", "row_only"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
