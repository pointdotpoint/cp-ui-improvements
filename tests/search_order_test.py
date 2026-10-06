"""Test for the grid's order and search (OptionGridOverlay.reds BuildOrder / FilterSlots /
CCUI_MatchesSearch / CCUI_Trim, and the page the grid opens on in Open): a Python port run on
random rows (display labels, internal names, favorites, current entry) and random search texts.
Checks that favorites come first in list order, then the rest in list order; that the filter
keeps exactly the entries whose label or internal name contains the trimmed, lowercased text,
in display order; that an empty (or all-space) search keeps everything; and that the grid opens
on the page holding the current entry (the first page when the current entry isn't listed).
Mutations of the port must be caught. Keep in step with the .reds logic.
"""
import random

PAGE = 27

def trim(text, mutation=None):                           # CCUI_Trim (spaces only)
    if mutation == "no_trim":
        return text
    return text.strip(" ")

def build_order(count, favs, mutation=None):             # BuildOrder
    order = [i for i in range(count) if i in favs]
    rest = [i for i in range(count) if i not in favs]
    return order + rest if mutation != "favs_last" else rest + order

def matches(labels, names, i, search, mutation=None):    # CCUI_MatchesSearch
    if search in labels[i].lower():
        return True
    return mutation != "label_only" and search in names[i].lower()

def filter_slots(order, labels, names, search, mutation=None):  # FilterSlots
    return [i for i in order if len(search) == 0 or matches(labels, names, i, search, mutation)]

def open_page(slots, current):                           # Open: m_page
    pos = slots.index(current) if current in slots else -1
    pages = 1 if not slots else (len(slots) - 1) // PAGE + 1
    return min(max(0, pos) // PAGE, pages - 1)

WORDS = ["Bob", "Pony", "Tail", "Braid", "Buzz", "Mohawk", "Curly", "Afro", "Bun"]

def run(seeds=3000, mutation=None):
    for seed in range(seeds):
        rnd = random.Random(seed)
        count = rnd.randint(0, 120)
        labels = [f"{rnd.choice(WORDS)} {rnd.choice(WORDS)}" for _ in range(count)]
        names = [f"hx_{rnd.choice(WORDS).lower()}_{i:02d}" for i in range(count)]
        favs = set(rnd.sample(range(count), rnd.randint(0, min(count, 15)))) if count else set()
        order = build_order(count, favs, mutation)
        want_order = sorted(favs) + [i for i in range(count) if i not in favs]
        if order != want_order:
            return (seed, "favorites not first in list order")
        raw = rnd.choice(["", "   ", rnd.choice(WORDS), " " + rnd.choice(WORDS).upper() + " ",
                          f"_{rnd.randint(0, 99):02d}", "hx_", "zzz"])
        search = trim(raw, mutation).lower()
        slots = filter_slots(order, labels, names, search, mutation)
        text = raw.strip(" ").lower()
        want = [i for i in want_order
                if not text or text in labels[i].lower() or text in names[i].lower()]
        if slots != want:
            return (seed, "filter kept the wrong entries", repr(raw))
        if count:
            current = rnd.randrange(count)
            page = open_page(slots, current)
            if current in slots and slots.index(current) // PAGE != page:
                return (seed, "opens on the wrong page")
            if current not in slots and page != 0:
                return (seed, "opens past the first page without the current entry")
    return None

MUTATIONS = ["no_trim", "favs_last", "label_only"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(1500, m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
