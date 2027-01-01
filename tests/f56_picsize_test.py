"""The size check of F56's launches (tests/ingame/F56/picsize.py): right sizes pass, wrong ones and black bars are named, what can't be judged yet is left alone."""
import pathlib, sys
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "ingame/F56"))
from PIL import Image
from picsize import check

def pic(size, box=None):
    im = Image.new("RGB", size); im.paste((70, 40, 45), box or (0, 0, *size)); return im
S, B = (1280, 720), (2560, 1440)
cases = [("right, small", pic(S), S, ""), ("right, big", pic(B), B, ""), ("#1046: smaller, with bars", pic((1152, 720), (0, 36, 1152, 684)), S, "1152x720 (picture without black 1152x648), wanted 1280x720"),
         ("the small size where the big one is wanted", pic(S), B, "1280x720"), ("bars above and below", pic(S, (0, 36, 1280, 684)), S, "1280x648 between"), ("bars left and right", pic(B, (128, 0, 2432, 1440)), B, "2304x1440 between"),
         ("a logo on black", pic(S, (500, 300, 780, 420)), S, None), ("black", pic(S, (0, 0, 1, 1)), S, None), ("placeholder", pic((64, 64)), S, None)]
bad = [f"{n}: {check(im, w)!r}" for n, im, w, want in cases if not (check(im, w) == want if not want else want in (check(im, w) or ""))]
for b in bad: print("FAIL:", b)
print("RESULT:", "FAIL" if bad else "PASS")
