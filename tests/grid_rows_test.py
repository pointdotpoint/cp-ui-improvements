"""Test for the rules that decide which creator rows get a grid and how a row is told apart
(GridTargets.reds: CCUI_GetsGrid, CCUI_MinGridEntries, CCUI_RowKey, CCUI_KeyIsFree, CCUI_FavoriteKey
and the three entry adapters), feature F40.

Python ports. Since 1.2.0 every vanilla 'Selector' row with two or more entries gets a grid:
morph rows (morphNames), switcher rows (options) and appearance rows without thumbnails
(definitions). Colour rows (appearance with thumbnails, vanilla's 'ColorPicker') never do.
A row is keyed by its uiSlot, or by its internal name when it has none, so the nine rows that
had a grid up to 1.1.2 keep their keys and players keep their favorites. Two visible rows with
the same key and different names: the second stays vanilla. Mutations of the port must be
caught. Keep in step with the .reds logic.
"""
import itertools

NONE = "None"          # an unset CName

def is_valid(name):    # IsNameValid
    return name not in ("", NONE, None)

def min_grid_entries(mutation=None):
    if mutation == "single_entry":
        return 1
    if mutation == "three_entries":
        return 3
    return 2

def gets_grid(uses_color_picker, count, mutation=None):
    if uses_color_picker and mutation != "color_rows":
        return False
    return count >= min_grid_entries(mutation)

def uses_color_picker(kind, use_thumbnails):   # vanilla CreateEntry's own condition
    return kind == "appearance" and use_thumbnails

def entry_count(info, mutation=None):
    if info["kind"] == "switcher":
        return len(info["options"])
    if info["kind"] == "morph":
        return len(info["morphNames"])
    if info["kind"] == "appearance" and mutation != "no_appearance":
        return len(info["definitions"])
    return 0

def entry_name(info, i, mutation=None):
    if not 0 <= i < entry_count(info, mutation):
        return NONE
    if info["kind"] == "switcher":
        return info["options"][i]
    if info["kind"] == "morph":
        return info["morphNames"][i]
    return info["definitions"][i]

def row_key(ui_slot, name, mutation=None):
    if mutation == "name_first":
        return name if is_valid(name) else ui_slot
    if is_valid(ui_slot):
        return ui_slot
    if mutation == "no_fallback":
        return NONE
    return name

def key_is_free(keys, names, key, name, mutation=None):
    """keys/names: the rows already given a grid in this list."""
    if mutation == "always_free":
        return True
    for k, n in zip(keys, names):
        if k == key and (n != name) != (mutation == "same_name_clashes"):
            return False
    return True

def favorite_key(info, i, mutation=None):
    name = entry_name(info, i, mutation)
    if not is_valid(name):
        return NONE
    return row_key(info["uiSlot"], info["name"], mutation) + ":" + name

def info(kind, ui_slot, name, entries, use_thumbnails=False):
    d = {"kind": kind, "uiSlot": ui_slot, "name": name, "useThumbnails": use_thumbnails,
         "options": [], "morphNames": [], "definitions": []}
    d[{"switcher": "options", "morph": "morphNames", "appearance": "definitions"}[kind]] = entries
    return d

def build(rows, mutation=None):
    """CreateEntry over a list: the rows that end up with a grid, as (key, name)."""
    keys, names = [], []
    for r in rows:
        count = entry_count(r, mutation)
        if not gets_grid(uses_color_picker(r["kind"], r["useThumbnails"]), count, mutation):
            continue
        key = row_key(r["uiSlot"], r["name"], mutation)
        if not is_valid(key) or not key_is_free(keys, names, key, r["name"], mutation):
            continue
        keys.append(key)
        names.append(r["name"])
    return list(zip(keys, names))

# The nine rows with a grid up to 1.1.2, with the favorite keys 1.1.1 wrote: "<uiSlot>:<entry>".
LEGACY = [("switcher", "hairstyle"), ("morph", "mouth"), ("morph", "nose"), ("morph", "jaw"),
          ("morph", "ear"), ("switcher", "cyberware_switcher"),
          ("switcher", "facial_tattoo_switcher"), ("switcher", "piercings"),
          ("switcher", "makeupEyes")]

def run(mutation=None):
    m = mutation
    # 1. Which rows.
    for picker, count in itertools.product((True, False), range(0, 6)):
        if gets_grid(picker, count, m) != (not picker and count >= 2):
            return ("gets_grid", picker, count)
    # 2. Every kind of Selector row, with and without a uiSlot; colour rows never.
    e3 = ["a", "b", "c"]
    rows = [info("morph", "eyes", "eyes", e3), info("switcher", "eyebrows", "eyebrows", e3),
            info("appearance", "skin_type", "skin_type", e3),
            info("appearance", "eyes_color", "eyes_color", e3, use_thumbnails=True),
            info("switcher", NONE, "some_mod_section", e3),
            info("morph", "breast", "breast", ["only"]),
            info("appearance", "teeth", "teeth", ["x", "y"])]
    got = build(rows, m)
    want = [("eyes", "eyes"), ("eyebrows", "eyebrows"), ("skin_type", "skin_type"),
            ("some_mod_section", "some_mod_section"), ("teeth", "teeth")]
    if got != want:
        return ("build", got)
    # 3. The appearance adapter reads definitions.
    skin = rows[2]
    if entry_count(skin, m) != 3 or entry_name(skin, 1, m) != "b" or entry_name(skin, 3, m) != NONE:
        return ("appearance adapter",)
    # 4. Legacy rows: same row key and favorite keys as 1.1.1, whatever their internal name.
    for kind, slot in LEGACY:
        r = info(kind, slot, slot + "_internal", ["h_01", "h_02"])
        if row_key(r["uiSlot"], r["name"], m) != slot:
            return ("legacy row key", slot)
        if favorite_key(r, 1, m) != slot + ":h_02" or favorite_key(r, 2, m) != NONE:
            return ("legacy favorite key", slot)
    # 5. No uiSlot: keyed by name, favorites too.
    mod_row = rows[4]
    if row_key(NONE, "some_mod_section", m) != "some_mod_section" or row_key("", "x", m) != "x":
        return ("name fallback",)
    if favorite_key(mod_row, 0, m) != "some_mod_section:a":
        return ("favorite key without uiSlot",)
    # 6. Key clash: the second row stays vanilla; the same row again does not clash.
    clash = [info("switcher", "piercings", "piercings_a", e3), info("switcher", "piercings", "piercings_b", e3),
             info("morph", "nose", "nose", e3)]
    if build(clash, m) != [("piercings", "piercings_a"), ("nose", "nose")]:
        return ("clash", build(clash, m))
    if not key_is_free(["nose"], ["nose"], "nose", "nose", m) or not key_is_free([], [], "nose", "nose", m):
        return ("same row is free",)
    if key_is_free(["nose", "ear"], ["nose", "ear"], "ear", "other", m):
        return ("clash later in the list",)
    return None

MUTATIONS = ["single_entry", "three_entries", "color_rows", "no_appearance", "name_first",
             "no_fallback", "always_free", "same_name_clashes"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
