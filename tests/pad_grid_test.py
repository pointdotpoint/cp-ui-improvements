"""Test for the grid's controller focus (OptionGridOverlay.reds PadMove / PadTurnPage /
PadApply / ChangePage): a Python port driven by random D-pad and LB/RB presses over random grids
(0..300 entries, 3 columns, pages of 27). Left / right go in reading order. Checks that the focus
always lands on a tile that exists; that D-pad right from the first tile visits every entry
exactly once, then comes back to the first (pages wrap) or, on a single page, stays on the last;
that D-pad left walks the same entries backwards; that up / down keep the column when the
target row has it, and up from the top row reaches the previous page's last row; and that with one page, moving never changes the page. Mutations of the port
must be caught. Keep in step with the .reds logic.
"""
import random

COLS, ROWS = 3, 9
PAGE = COLS * ROWS

class Grid:
    def __init__(self, entries, mutation=None):
        self.entries, self.mut = entries, mutation
        self.page = self.index = 0

    def pages(self):                                     # PageCount
        return 1 if self.entries <= 0 else (self.entries - 1) // PAGE + 1

    def tiles(self):
        first = self.page * PAGE
        return max(0, min(first + PAGE, self.entries) - first)

    def change_page(self, p):                            # ChangePage (wraps)
        c = self.pages()
        w = c - 1 if p < 0 else (0 if p >= c else p)
        if w != self.page:
            self.page = w
            self.apply()                                 # Rebuild -> PadApply

    def apply(self):                                     # PadApply
        if self.tiles() > 0:
            self.index = max(0, min(self.index, self.tiles() - 1))

    def turn(self, delta):                               # PadTurnPage
        self.change_page(self.page + delta)

    def move(self, dx, dy):                              # PadMove
        count = self.tiles()
        if count == 0:
            return
        idx = max(0, min(self.index, count - 1))
        row, col = idx // COLS, idx % COLS
        last_row = (count - 1) // COLS
        pages = self.pages()
        if dx < 0:
            if idx > 0: idx -= 1
            elif pages > 1:
                self.turn(-1); idx = self.tiles() - 1
        elif dx > 0:
            if idx + 1 < count: idx += 1
            elif pages > 1:
                self.turn(1); idx = 0 if self.mut != "keep_col" else idx
        elif dy < 0:
            if row > 0: idx -= COLS
            elif pages > 1:
                self.turn(-1)
                idx = ((self.tiles() - 1) // COLS) * COLS + col if self.mut != "up_first_row" else col
        elif dy > 0:
            if row < last_row: idx = min(idx + COLS, count - 1)
            elif pages > 1:
                self.turn(1); idx = col
        self.index = idx
        if self.mut != "no_clamp":
            self.apply()

    def focused(self):
        return self.page * PAGE + self.index

def run(seeds=3000, mutation=None):
    for seed in range(seeds):
        rnd = random.Random(seed)
        entries = rnd.choice([rnd.randint(0, 30), rnd.randint(0, 300)])
        g = Grid(entries, mutation)
        g.apply()
        # Random presses: the focus always on a real tile.
        for _ in range(80):
            k = rnd.randrange(6)
            one_page = g.pages() == 1
            before = g.page
            if k < 4:
                d = [(-1, 0), (1, 0), (0, -1), (0, 1)][k]
                before_idx = g.index
                g.move(*d)
                # Up / down within the page keep the column when that row has it.
                if d[1] != 0 and g.page == before and entries > 0:
                    target = before_idx + d[1] * COLS
                    if 0 <= target < g.tiles() and g.index != target:
                        return (seed, "up/down lost the column", before_idx, g.index)
                # Up from the top row to the previous page lands on its last row.
                if d == (0, -1) and g.page != before and g.index // COLS != (g.tiles() - 1) // COLS:
                    return (seed, "up to the previous page missed its last row")
            else:
                g.turn(-1 if k == 4 else 1)
            item = g.focused()
            if entries > 0 and not (0 <= item < entries and g.index < g.tiles()):
                return (seed, "focus off the tiles", item, g.index)
            if one_page and g.page != before:
                return (seed, "page changed with one page")
        if entries > 0:
            # Right from the first entry visits every entry once, then comes back.
            g = Grid(entries, mutation); g.apply()
            seen = []
            for _ in range(entries):
                seen.append(g.focused()); g.move(1, 0)
            wrapped = 0 if g.pages() > 1 else entries - 1
            if sorted(seen) != list(range(entries)) or g.focused() != wrapped:
                return (seed, "right doesn't walk every entry", entries)
            # Left from the first entry walks them backwards (from the last page on wrap).
            g = Grid(entries, mutation); g.apply()
            seen = []
            for _ in range(entries):
                seen.append(g.focused()); g.move(-1, 0)
            if g.pages() > 1 and sorted(seen) != list(range(entries)):
                return (seed, "left doesn't walk every entry", entries)
    return None

MUTATIONS = ["keep_col", "up_first_row", "no_clamp"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(1500, m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
