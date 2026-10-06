"""Test for CCUI_PageSlots (OptionGridOverlay.reds): the page numbers the grid's footer shows.
A Python port run on every page count 1..60 and every current page. Checks that there are
exactly min(count, 7) slots; every page when they fit; that the current, first and last pages
are shown, in increasing order; that the pages next to the current one are shown; and that a
"..." (-1) stands for at least two pages (one hidden page would just as well be a number) and
never sits at either end. Mutations of the port must be caught. Keep in step with the .reds logic.
"""

MAX = 7

def page_slots(count, current, mutation=None):
    slots = []
    if count <= MAX:
        return list(range(count))
    cur = max(0, min(current, count - 1))
    near_start = MAX - 3 if mutation != "start_edge" else MAX - 2
    if cur < near_start:
        slots += list(range(MAX - 2)) + [-1, count - 1]
    elif cur > count - MAX + 2 or (mutation == "end_edge" and cur == count - MAX + 2):
        slots += [0, -1] + list(range(count - (MAX - 2), count))
    else:
        half = (MAX - 5) // 2
        lo = cur - half if mutation != "off_by_one" else cur - half + 1
        slots += [0, -1] + list(range(lo, cur + half + 1)) + [-1, count - 1]
    return slots

def check(count, current, slots):
    if len(slots) != min(count, MAX):
        return "wrong number of slots"
    pages = [p for p in slots if p >= 0]
    if pages != sorted(pages) or len(set(pages)) != len(pages):
        return "pages out of order or repeated"
    if count <= MAX and pages != list(range(count)):
        return "not every page shown when they fit"
    for must in (0, count - 1, current):
        if must not in pages:
            return f"page {must} missing"
    for near in (current - 1, current + 1):
        if 0 <= near < count and near not in pages:
            return f"neighbour {near} missing"
    if slots and (slots[0] == -1 or slots[-1] == -1):
        return "gap at an end"
    for i, p in enumerate(slots):
        if p == -1:
            before, after = slots[i - 1], slots[i + 1]
            if after - before - 1 < 2:
                return "gap hides fewer than two pages"
    return None

def run(mutation=None):
    for count in range(1, 61):
        for current in range(count):
            problem = check(count, current, page_slots(count, current, mutation))
            if problem:
                return (count, current, problem)
    return None

MUTATIONS = ["start_edge", "end_edge", "off_by_one"]

if __name__ == "__main__":
    failure = run()
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if run(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
