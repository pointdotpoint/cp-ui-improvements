"""TEST ONLY. Does the hidden game draw the size the scripts count in? (#1046: the 2.31 copy drew 1152x720 with black bars in a 1280x720 window)"""
import numpy as np

def check(im, want):
    """None: can't tell yet (placeholder of the first frames, black screen). "": as wanted. Otherwise what is wrong, with both sizes."""
    w, h = im.size
    if w < 640: return None
    a = np.asarray(im.convert("RGB")).max(axis=2) > 12; ys, xs = np.nonzero(a.any(axis=1))[0], np.nonzero(a.any(axis=0))[0]
    if not len(ys) or a.mean() < .01: return None
    x0, x1, y0, y1 = xs[0], w - 1 - xs[-1], ys[0], h - 1 - ys[-1]        # black at each edge
    if (w, h) != tuple(want): return f"the game draws {w}x{h} (picture without black {w - x0 - x1}x{h - y0 - y1}), wanted {want[0]}x{want[1]}"
    # bars: the same on two opposite sides, nothing on the other two. A logo on black has all four
    if (y0 >= 4 and abs(y0 - y1) <= 3 and x0 + x1 < 4) or (x0 >= 4 and abs(x0 - x1) <= 3 and y0 + y1 < 4):
        return f"the game draws {w - x0 - x1}x{h - y0 - y1} between black bars, wanted {want[0]}x{want[1]}"
    return "" if x0 + x1 < 4 and y0 + y1 < 4 else None        # content up to every edge, or a logo on black
