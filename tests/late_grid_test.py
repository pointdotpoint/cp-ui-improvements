"""Test for rows whose entries change after the list was built (F40 review, 2026-12-25):
CCUI_UpdateRow and CCUI_OnRowOption (MenuHooks.reds), CCUI_SetGallery and the texture names
(SelectorGallery.reds), OptionRowCollapser.Adopt (RowCollapse.reds), CCUI_KeyIsFree.

Vanilla builds the list once and then swaps options in place (SetOption / ResetOption): Lip Makeup
starts with one entry and has many after a lip style pick. Python port of the row, the menu's
tracking and the minimizer. After any sequence of option swaps, minimizing and grid openings:
a row has the grid exactly when it has 2+ entries, isn't a color row and no other row holds its
key; a minimized row's button is hidden and dead, and works once expanded; a grid never stays
open on a row that lost it; the row wears the matching textures. Mutations must be caught, one of
them the behavior up to the review (decided once, at build). Keep in step with the .reds logic.
"""
import itertools

def gallery_part(part):                 # CCUI_GalleryPart
    if part.startswith("cell_option_"): return "cell_gallery_" + part[len("cell_option_"):]
    return {"arrows_idle": "arrow_gal_idle", "arrow_left": "arrow_gal_left", "arrow_right": "arrow_gal_right"}.get(part, part)

def option_part(part):                  # CCUI_OptionPart
    if part == "cell_gallery_centre": return "cell_option_idle"
    if part == "arrow_gal_centre": return "arrows_idle"
    if part.startswith("cell_gallery_"): return "cell_option_" + part[len("cell_gallery_"):]
    return {"arrow_gal_idle": "arrows_idle", "arrow_gal_left": "arrow_left", "arrow_gal_right": "arrow_right"}.get(part, part)

class Row:
    def __init__(self, key, m):
        self.key, self.m, self.count = key, m, 0
        self.gallery = False; self.left = 450; self.cell = "cell_option_idle"
        self.btn = None                 # [visible, opacity, interactive]
        self.collapsed = False; self.saved = None
    def set_entries(self, count):       # vanilla SetOption -> RefreshView (wrapped: remap)
        self.count = count
        self.cell = "cell_option_idle" if count > 1 else "cell_option_disabled"
        if self.gallery: self.cell = gallery_part(self.cell)
    def reset(self): self.count = 0     # vanilla ResetOption: no RefreshView
    def set_gallery(self, on):
        if self.gallery == on: return
        self.gallery = on
        if on:
            if self.btn is None:
                self.btn = [True, 1.0, True]
                if self.collapsed and self.m != "no_adopt": self.adopt()
            self.btn[0] = True; self.left = 300; self.cell = gallery_part(self.cell)
        else:
            self.btn[0] = False
            if self.m != "keeps_width": self.left = 450
            if self.m != "keeps_textures": self.cell = option_part(self.cell)
    def adopt(self):
        self.saved = self.btn[1:]; self.btn[1:] = [0.0, False]
    def collapse(self, on):
        if on == self.collapsed: return
        self.collapsed = on
        if on and self.btn: self.adopt()
        elif not on and self.saved: self.btn[1:] = self.saved; self.saved = None

class Menu:
    def __init__(self, rows, m):
        self.m, self.rows, self.tracked, self.keys, self.open = m, rows, [], [], None
        for r in rows: self.update(r)
    def key_is_free(self, key, place):  # CCUI_KeyIsFree
        if self.m == "always_free": return True
        return not any(k == key and (i != place or self.m == "clashes_with_itself") for i, k in enumerate(self.keys))
    def update(self, r):                # CCUI_UpdateRow
        place = self.tracked.index(r) if r in self.tracked else -1
        on = r.count >= 2 and self.key_is_free(r.key, place)
        if on and place < 0: self.tracked.append(r); self.keys.append(r.key)
        r.set_gallery(on or (self.m == "never_drops" and r.gallery))
    def swapped(self, r):               # CCUI_OnRowOption
        if self.m == "built_once": return
        self.update(r)
        if self.open is r and not r.gallery and self.m != "stays_open": self.open = None
    def click(self, r):
        if r.btn and r.btn[0] and r.btn[2] and r.gallery and r.count > 1: self.open = r

def check(menu):
    for r in menu.rows:
        holder = next((t for t in menu.tracked if t.key == r.key), None)
        want = r.count >= 2 and holder is r
        if r.gallery != want: return "grid", r.key, r.count, r.gallery
        shown = bool(r.btn) and r.btn[0] and r.btn[1] > 0; live = bool(r.btn) and r.btn[0] and r.btn[2]
        if shown != (want and not r.collapsed) or live != shown: return "button", r.key, r.btn, r.collapsed
        if r.left != (300 if want else 450): return "layout", r.key
        if r.cell.startswith("cell_gallery_") != want: return "textures", r.key, r.cell
        if menu.open is r and not want: return "open without a grid", r.key
    if len({r.key for r in menu.rows if r.gallery}) != sum(r.gallery for r in menu.rows): return ("two rows, one key",)

ACTIONS = ["a1", "a2", "a9", "a0", "b1", "b2", "min_a", "max_a", "click_a", "click_b"]

def run(m=None):
    for part in ("cell_option_idle", "cell_option_left", "cell_option_right", "cell_option_disabled", "arrows_idle", "arrow_left", "arrow_right"):
        if gallery_part(part) == part or option_part(gallery_part(part)) != part: return "part", part
    if option_part("cell_gallery_centre") != "cell_option_idle" or option_part("arrow_gal_centre") != "arrows_idle": return ("centre",)
    for keys, start, seq in itertools.product((("lips", "hair"), ("same", "same")), ((1, 1), (1, 3), (5, 3)), itertools.product(ACTIONS, repeat=4)):
        a, b = Row(keys[0], m), Row(keys[1], m)
        a.set_entries(start[0]); b.set_entries(start[1])
        menu = Menu([a, b], m)
        for act in ("",) + seq:
            r = b if act.endswith("b") or act.startswith("b") else a
            if act[-1:].isdigit():
                n = int(act[1:]); r.set_entries(n) if n else r.reset(); menu.swapped(r)
            elif act.startswith("click"): menu.click(r)
            elif act: r.collapse(act == "min_a")
            bad = check(menu)
            if bad: return keys, start, seq, bad
    return None

MUTATIONS = ["built_once", "never_drops", "no_adopt", "stays_open", "keeps_width", "keeps_textures", "always_free", "clashes_with_itself"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
