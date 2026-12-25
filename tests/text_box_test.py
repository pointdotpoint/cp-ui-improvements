"""Test that every fixed-size text of the grid fits its box (F40 review, 2026-12-25). Reads the .reds.

The game drops a whole line that is taller than its box when the text has a DotsEnd overflow: the
grid's title (56 in a 70 high box) was blank from 1.1.0 to 1.1.2. A line of the game's Rajdhani
font is 1.276 times the font size high (ascent 0.93 + descent 0.346 of the font files).
"""
import pathlib, re

LINE = 1.276
SRC = pathlib.Path(__file__).parent.parent / "src/r6/scripts/CPUIImprovements/CharacterCreator"
MAKE = re.compile(r'let (\w+) = CCUI_MakeText\(.*, (\d+), n"[^"]+", CCUI_\w+\(\)\);')

def line_box(size): return size * 1.4   # CCUI_LineBox (Style.reds)

def boxes(text):
    """(widget, font size, box height) of each text with a fixed box and an overflow policy"""
    out = []
    for m in MAKE.finditer(text):
        name, size = m[1], int(m[2]); rest = text[m.end():]; nxt = MAKE.search(rest); rest = rest[:nxt.start()] if nxt else rest
        box = re.search(rf'\b{name}\.SetSize\(Vector2\([^,]+, (?:CCUI_LineBox\((\d+)\)|([\d.]+))\)\)', rest)
        if box and f'{name}.SetOverflowPolicy' in rest: out.append((name, size, line_box(int(box[1])) if box[1] else float(box[2])))
    return out

def too_small(found): return [b for b in found if b[2] + 0.5 < b[1] * LINE]     # 22 in 28 (28.1) is drawn in game

if __name__ == "__main__":
    found = [b for f in sorted(SRC.glob("*.reds")) for b in boxes(f.read_text())]
    old = 'let title = CCUI_MakeText("", 56, n"Semi-Bold", CCUI_Red());\ntitle.SetSize(Vector2(textW, 70.0));\ntitle.SetOverflowPolicy(textOverflowPolicy.DotsEnd);'
    fails = [f"line taller than its box: {b}" for b in too_small(found)]
    if not {"title", "info", "label", "sub"} <= {b[0] for b in found}: fails.append(f"texts not found, only {found}")
    if not too_small(boxes(old)): fails.append("the 1.1.2 title is not caught")
    port = re.search(r'func CCUI_LineBox\(size: Int32\) -> Float = Cast<Float>\(size\) \* ([\d.]+)', (SRC / "Style.reds").read_text())
    if not port or float(port[1]) != line_box(1): fails.append("CCUI_LineBox differs from the port")
    for f in fails: print("FAIL:", f)
    print("RESULT:", "PASS" if not fails else "FAIL")
