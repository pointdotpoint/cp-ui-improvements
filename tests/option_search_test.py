"""Test for the search bar above the options list (OptionSearch.reds: CCUI_FoldTable, CCUI_HasWords,
Fold, ReadRows, Filter, OnInput, Rebuilt).

Three parts:
  - matching: words, parts of words, case, accents, internal names, languages without spaces;
  - the list: rows are only hidden, so vanilla's lookups by position (RefreshList, UpdateOption)
    still hit their own row; rows another mod hid stay hidden; clearing brings back exactly what
    was there; a rebuilt list is filtered again; a row that is hidden loses its hover marks;
  - work: a change of the text touches only the rows that change.
The accent table is read from the .reds file. Mutations of the port must be caught.
"""
import itertools, pathlib, random, re

SRC = (pathlib.Path(__file__).resolve().parent.parent
       / "src/r6/scripts/CPUIImprovements/CharacterCreator/OptionSearch.reds").read_text(encoding="utf-8")

def fold_table():
    """CCUI_FoldTable(): "a àáâ" means à, á and â count as a."""
    body = re.search(r"func CCUI_FoldTable\(\).*?\n}", SRC, re.S).group(0)
    return [tuple(g.split(" ")) for g in re.findall(r'"([^"]+)"', body)]

TABLE = fold_table()

def fold(text, mutation=None):              # Fold(UTF8StrLower(text))
    text = text if mutation == "case" else text.lower()
    if len(text.encode()) == len(text) or mutation == "letters_not_bytes":
        return text
    if mutation == "accents":
        return text
    for plain, others in TABLE:
        for c in others:
            text = text.replace(c, plain)
    return text

def has_words(text, words, mutation=None):  # CCUI_HasWords
    if mutation == "any_word" and words:
        return any(w in text for w in words)
    if mutation == "word_start":
        return all(any(t.startswith(w) for t in text.split()) for w in words)
    return all(w in text for w in words)

class Row:
    def __init__(self, label, slot, name=None, hidden=False):
        self.label, self.slot, self.name = label, slot, name or slot
        self.visible = not hidden
        self.theirs = hidden                # hidden by another mod
        self.hovered = False
        self.updated = 0
    def text(self):                         # CCUI_SearchText
        return f"{self.label} {self.slot} {self.name}"

class Search:
    def __init__(self, rows, mutation=None):
        self.list, self.mutation = rows, mutation
        self.text = ""
        self.rows, self.names, self.shown, self.count = [], [], [], 0
        self.calls = 0
        self.all = ""

    def set_visible(self, row, on):
        self.calls += 1
        row.visible = on
        if not on and self.mutation != "keeps_hover":
            row.hovered = False

    def read_rows(self):
        for i, row in enumerate(self.rows):
            if not self.shown[i]:
                row.visible = True
        self.count = len(self.list)
        self.rows = [r for r in self.list if r.visible or self.mutation == "takes_hidden"]
        all_ = "\n".join(r.text().replace("\n", " ") for r in self.rows)
        if (all_ != self.all or not self.names) and not (self.mutation == "stale_names" and len(self.names) == len(self.rows)):
            self.all, self.names = all_, fold(all_, self.mutation).split("\n")
        if self.mutation == "no_internal":
            self.names = [fold(r.label) for r in self.rows]
        self.shown = [True] * len(self.rows)

    def filter(self):
        words = fold(self.text, self.mutation).split()
        found = 0
        for i, row in enumerate(self.rows):
            show = has_words(self.names[i], words, self.mutation)
            found += show
            if show != self.shown[i] or self.mutation == "touches_all":
                self.shown[i] = show
                if self.mutation == "removes" and not show:
                    self.list.remove(row)
                else:
                    self.set_visible(row, show)
        self.nothing = bool(self.rows) and not found

    def click(self):                        # the player enters the bar
        self.read_rows()
        self.filter()

    def type(self, text):                   # OnInput
        if text == self.text:
            return
        self.text = text
        if self.count != len(self.list):
            self.read_rows()
        self.filter()

    def rebuilt(self, rows):                # InitializeList
        self.list = rows
        self.rows, self.names, self.shown, self.count = [], [], [], 0
        if self.text and self.mutation != "forgets_rebuild":
            self.read_rows()
            self.filter()

def refresh_list(rows):
    """Vanilla: option i goes to child i of the list."""
    for i, row in enumerate(rows):
        row.updated = i

def options():
    names = [("Voice Tone", "voice_tone"), ("Skin Tone", "skin_color"), ("Skin Type", "skin_type"),
             ("Hairstyle", "hairstyle"), ("Hair Color", "hair_color"), ("Eyes", "eyes"),
             ("Eyebrows", "eyebrows"), ("Eyelash Color", "eyelash_color"), ("Beard", "beard"),
             ("Blemishes", "makeupPimples"), ("OFF", "mch_hair_part_01"), ("Piercings", "piercings"),
             ("Pubic Hair Style", "pubic_hair"), ("Pubic Hair Color", "pubic_hair_color")]
    return [Row(*n) for n in names]

def seen(rows):
    return [r.label for r in rows if r.visible]

def matching(mutation=None):
    def hits(label, slot, typed):
        return has_words(fold(f"{label} {slot}", mutation), fold(typed, mutation).split(), mutation)
    cases = [
        ("Hairstyle", "hairstyle", "hair", True), ("Hairstyle", "hairstyle", "HAIR", True),
        ("Hairstyle", "hairstyle", "style", True), ("Hair Color", "hair_color", "hair col", True),
        ("Hair Color", "hair_color", "col hair", True), ("Hair Color", "hair_color", "  hair  ", True),
        ("Hairstyle", "hairstyle", "hair col", False), ("Eyebrows", "eyebrows", "hair", False),
        ("Beard", "beard", "hair", False), ("Skin Tone", "skin_color", "", True), ("Skin Tone", "skin_color", "   ", True),
        ("Lábios", "mouth", "labios", True), ("LÁBIOS", "mouth", "lábios", True), ("Labios", "mouth", "lábios", True),
        ("Włosy", "x", "wlosy", True), ("Größe", "x", "grosse", True), ("Причёска", "hairstyle", "прическа", True),
        ("ПРИЧЁСКА", "x", "причёс", True), ("发型", "hairstyle", "发", True), ("发型", "hairstyle", "hair", True),
        ("髪の色", "hair_color", "色", True), ("Kaş", "x", "kas", True), ("Çene", "jaw", "cene", True),
        ("Vlasy", "x", "vlásy", True), ("Eye Makeup", "makeupEyes", "makeupeyes", True),
    ]
    for label, slot, typed, want in cases:
        if hits(label, slot, typed) != want:
            return (label, slot, typed, "expected", want)
    return None

def lists(mutation=None):
    rows = options()
    s = Search(rows, mutation)
    s.click()
    s.type("HAIR")
    if seen(rows) != ["Hairstyle", "Hair Color", "OFF", "Pubic Hair Style", "Pubic Hair Color"]:
        return ("hair shows", seen(rows))
    s.type("QWERTY")
    if seen(rows) or not s.nothing:
        return ("no result", seen(rows), s.nothing)
    s.type("")
    if len(seen(rows)) != len(options()) or s.nothing:
        return ("cleared", seen(rows), s.nothing)

    # Every order of texts: positions hold, clearing restores, another mod's hidden row is left alone.
    texts = ["", "H", "HAIR", "HAIR C", "BROW", "ZZ", "COLOR"]
    for seq in itertools.product(texts, repeat=3):
        for hidden in (None, 4, 9):
            rows = options()
            if hidden is not None:
                rows[hidden].visible, rows[hidden].theirs = False, True
            before = list(rows)
            s = Search(rows, mutation)
            for text in seq:
                rows[3].hovered = True
                s.click()
                s.type(text)
                if rows != before:
                    return (seq, "the list's children changed")
                refresh_list(rows)
                if any(r.updated != before.index(r) for r in before):
                    return (seq, "an update went to another row")
                words = text.lower().split()
                for r in rows:
                    want = not r.theirs and all(w in r.text().lower() for w in words)
                    if r.visible != want:
                        return (seq, hidden, r.label, "visible", r.visible)
                    if r.hovered and not r.visible:
                        return (seq, "a hidden row kept its hover marks")
            s.type("")
            if [r.visible for r in rows] != [not r.theirs for r in rows]:
                return (seq, hidden, "clearing didn't restore the list")

    # A preset mod rebuilds the list while a text is in the bar; another mod adds a row later.
    rows = options()
    s = Search(rows, mutation)
    s.click()
    s.type("BROW")
    rows2 = options() + [Row("Brow Piercing", "x_brow")]
    s.rebuilt(rows2)
    if seen(rows2) != ["Eyebrows", "Brow Piercing"]:
        return ("rebuilt", seen(rows2))
    rows2.append(Row("Nose", "nose"))
    s.type("NOSE")
    if seen(rows2) != ["Nose"]:
        return ("a row added later", seen(rows2))

    # The game swaps the option inside a row (a randomize); the next click finds the new name.
    rows = options()
    s = Search(rows, mutation)
    s.click()
    rows[3].label = "Zebra"
    s.click()
    s.type("ZEBRA")
    if seen(rows) != ["Zebra"]:
        return ("a row's new name", seen(rows))

    # Only the rows that change are touched.
    rows = options()
    s = Search(rows, mutation)
    s.click()
    for text in ["H", "HA", "HAI", "HAIR", "HAI", "HA", "H", ""]:
        was, s.calls = [r.visible for r in rows], 0
        s.type(text)
        if s.calls != sum(a != r.visible for a, r in zip(was, rows)):
            return (text, "touched", s.calls, "rows")
    return None

def bar_right():
    """The bar's place, from the list's numbers in each game version's widget file (read 2026-12-28).
    The line of a row's frame: from 32 to 945 inside a row; everything is counted from the area's right edge."""
    assert "return sliderWidth + scrollRight + scrollWidth - listLeft - 945.0;" in SRC
    for version, slider, width, right, left, want in (("2.31 and Appearance Change Unlocker", 100, 2020, 10, 1010, 175), ("2.5 and 2.51", 100, 1000, 10, 0, 165)):
        got = slider + right + width - left - 945
        row = slider + right + width - left                     # a row's left edge
        if got != want or (got + 913, got) != (row - 32, row - 945):
            return f"{version}: {got}"
    return None

def table_ok():
    """Lower case only, no letter twice, nothing that maps to itself."""
    letters = "".join(o for _, o in TABLE)
    return len(TABLE) > 10 and letters == letters.lower() and len(set(letters)) == len(letters) \
        and not any(c.isascii() for c in letters)

MUTATIONS = ["case", "accents", "any_word", "word_start", "no_internal", "takes_hidden", "removes",
             "forgets_rebuild", "touches_all", "keeps_hover", "stale_names", "letters_not_bytes"]

if __name__ == "__main__":
    failure = matching() or lists() or bar_right() or (None if table_ok() else "the accent table is malformed")
    if failure: print("FAIL:", failure)
    missed = [m for m in MUTATIONS if matching(m) is None and lists(m) is None]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not failure and not missed else "FAIL")
