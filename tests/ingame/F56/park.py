"""TEST ONLY. The old Appearance Change Unlocker (up to 2.3.2) brings its own copy of the creator's page; for a launch without it its files wait outside the game.
  park.py out <game> <new folder on the same disk>    moves them there, checks that no other archive has the page
  park.py back <that folder>                          moves them back and compares every file
Moves only, never deletes. Something new at a place they belong to goes to <folder>/new/."""
import hashlib, json, os, pathlib, struct, sys

PLACES = ("archive/pc/mod/AppearanceChangeUnlocker.archive", "r6/scripts/appearanceChangeUnlocker", "bin/x64/plugins/cyber_engine_tweaks/mods/AppearanceChangeUnlocker")
ARCHIVE = "fa2839aff7d56b22981eac0781dff791e1e58fc825be1d0f0e8640bc350b2906"      # 2.0.5 to 2.3.2 have the same one
PAGE = r"base\gameplay\gui\fullscreen\main_menu\character_creation_step_2.inkwidget"

def has_page(archive):
    """does the archive's list of files hold the page (FNV1a64 of its path)?"""
    v = 0xcbf29ce484222325
    for c in PAGE.encode(): v = ((v ^ c) * 0x100000001b3) % 2 ** 64
    with open(archive, "rb") as f:
        magic, _, at, size = struct.unpack("<4sIQI", f.read(20)); assert magic == b"RDAR", archive
        f.seek(at); d = f.read(size)
    return any(struct.unpack_from("<Q", d, 28 + 56 * i)[0] == v for i in range(struct.unpack_from("<I", d, 16)[0]))

def files(base):
    return {p.relative_to(base).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for q in PLACES for p in [base / q, *(base / q).rglob("*")] if p.is_file()}

def move(a, b): b.parent.mkdir(parents=True, exist_ok=True); os.rename(a, b)      # rename: fails on another disk instead of copying

def back(box):
    m = json.loads((box / "parked.json").read_text()); game = pathlib.Path(m["game"])
    for q in PLACES:
        if not (box / q).exists(): continue
        if (game / q).exists(): move(game / q, box / "new" / q); print("was there again, moved to", box / "new" / q)
        move(box / q, game / q)
    now = files(game); bad = sorted(k for k in set(now) | set(m["files"]) if now.get(k) != m["files"].get(k))
    print("Appearance Change Unlocker is back:", len(now), "files,", f"DIFFERENT: {bad}" if bad else "all as before"); return not bad

def out(game, box):
    there = files(game); assert there.get(PLACES[0]) == ARCHIVE, "not the unlocker's archive this is made for"
    box.mkdir(parents=True); (box / "parked.json").write_text(json.dumps({"game": str(game), "files": there}))
    try:
        for q in PLACES:
            if (game / q).exists(): move(game / q, box / q)
        assert files(box) == there and not files(game), "not everything moved"
        other = [str(a) for a in game.rglob("*.archive") if "archive/pc/content" not in a.as_posix() and has_page(a)]
        assert not other, f"the page is in another archive too: {other}"
    except BaseException: back(box); raise
    print("parked:", len(there), "files of Appearance Change Unlocker; no other mod's archive has the creator's page")

if __name__ == "__main__":
    if sys.argv[1] == "out": out(pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]))
    else: sys.exit(not back(pathlib.Path(sys.argv[2])))
