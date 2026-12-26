"""Test that no other click area of a row covers the grid button (local bug M6, 2026-12-25). Reads the .reds.

Appearance Change Unlocker replaces character_creation_step_2.inkwidget with its own copy, whose
"Selector" row has a third invisible click area, hitAreaMiddle: 100 x 170, top centre. It takes the
click where it overlaps the grid button, so the button's upper middle was dead with that mod.
The rows below are read from the widget files (row units, 4K); vanilla's is the same on 2.31, 2.5, 2.51.
The two click maps are turn #887's on that mod's row (1280x720 px from the button's middle, 3 units each).
"""
import pathlib, re

SRC = pathlib.Path(__file__).parent.parent / "src/r6/scripts/CPUIImprovements/CharacterCreator/SelectorGallery.reds"
ROW_W, ROW_H = 964, 204
SEAM = 3    # the game's own swatch row ("ColorPicker") has the same sizes, where ▷ reaches 3 units (1 px) into the middle
VANILLA = {"left": (22, 451, 72), "right": (30, 460, 72)}               # margin from its side, width, height; at the bottom
UNLOCKER = {**VANILLA, "middle": (0, 100, 170)}                         # top centre
DEAD_1_2_0 = {(x, y) for x in (-14, 0, 14) for y in (-8, -4, 0)}        # d5; the button's middle was hit to the pixel
DEAD_1_1_2 = {(x, y) for x in (-14, 0, 14) for y in (-8, -4)}           # d6; about 1 px lower than measured
POINTS = [(x, y) for x in (-40, -14, 0, 14, 40) for y in (-8, -4, 0, 4, 8)]

def sizes(text):
    """what the mod sets with the grid on: left width, right width, middle height, button size"""
    on = text[text.index("this.m_ccuiLeftWidth = left.GetWidth()"):]
    def num(p, t): m = re.search(p, t); return float(m[1]) if m else None
    b = re.search(r"btn\.SetSize\(Vector2\(([\d.]+), ([\d.]+)\)\)", text)
    return {"left": num(r"left\.SetWidth\(([\d.]+)\)", on), "right": num(r"right\.SetWidth\(([\d.]+)\)", on),
            "middle": num(r"middle\.SetHeight\(([\d.]+)\)", on), "button": (float(b[1]), float(b[2]))}

def rects(row, s):
    """x0, y0, x1, y1 of the button and of each area, with the mod's sizes where it sets one"""
    bw, bh = s["button"]; out = {"button": ((ROW_W - bw) / 2, ROW_H - bh, (ROW_W + bw) / 2, ROW_H)}
    for n, (m, w, h) in row.items():
        if n == "middle": out[n] = ((ROW_W - w) / 2, 0, (ROW_W + w) / 2, s[n] or h)
        else: w = s[n] or w; x = m if n == "left" else ROW_W - m - w; out[n] = (x, ROW_H - h, x + w, ROW_H)
    return out

def covering(row, s):
    r = rects(row, s); b = r.pop("button")
    return sorted(n for n, a in r.items() if min(a[2], b[2]) - max(a[0], b[0]) > SEAM and min(a[3], b[3]) - max(a[1], b[1]) > 0)

def dead(row, s, low=0.0):
    """points of the click map that another area takes; low: the real middle is that many px lower"""
    r = rects(row, s); b = r.pop("button"); cx, cy = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
    return {(x, y) for x, y in POINTS if any(a[0] <= cx + 3 * x <= a[2] and a[1] <= cy + 3 * (y + low) <= a[3] for a in r.values())}

if __name__ == "__main__":
    text = SRC.read_text(); s = sizes(text); old = {**s, "middle": None}; fails = []
    def check(ok, what): fails.append(what) if not ok else None
    for name, row in (("vanilla", VANILLA), ("Appearance Change Unlocker", UNLOCKER)):
        check(not covering(row, s), f"{name} row: {covering(row, s)} covers the grid button")
        check(not dead(row, s), f"{name} row: dead points {sorted(dead(row, s))}")
    check(dead(UNLOCKER, old) == DEAD_1_2_0, "the model doesn't give the click map d5")
    check(dead(UNLOCKER, old, 1.0) == DEAD_1_1_2, "the model doesn't give the click map d6")
    check(not dead(VANILLA, old), "the model has dead points on vanilla's row")
    for name, bad in (("middle not cut", old), ("middle cut too little", {**s, "middle": 140.0}),
                      ("left too wide", {**s, "left": 330.0}), ("right as vanilla", {**s, "right": None}), ("button too high", {**s, "button": (290.0, 90.0)})):
        check(covering(UNLOCKER, bad), f"mutation not caught: {name}")
    off = text[text.index("if !on {"):text.index("this.m_ccuiLeftWidth = left.GetWidth()")]
    for w, back in (("left", "SetWidth(this.m_ccuiLeftWidth)"), ("right", "SetWidth(this.m_ccuiRightWidth)"), ("middle", "SetHeight(this.m_ccuiMiddleHeight)")):
        check(f"{w}.{back}" in off, f"{w} isn't put back when the row loses its grid")
    for f in fails: print("FAIL:", f)
    print("RESULT:", "PASS" if not fails else "FAIL")
