// Which character-creator rows get a grid, and how to read their entries.
// Vanilla builds two kinds of row (characterCreationBodyMorphMenu.CreateEntry): 'ColorPicker' for
// the colour rows, which have the game's own swatch grid, and 'Selector' for everything else.
// Every Selector row with something to choose gets a grid, whatever mod added it. Its entries
// are switcher options (gameuiSwitcherInfo.options), morphs (gameuiMorphInfo.morphNames) or
// appearance definitions (gameuiAppearanceInfo.definitions: skin type, scars, teeth, ...).
module CPUIImprovements.CharacterCreator

// The fewest entries a row needs to get a grid.
public func CCUI_MinGridEntries() -> Int32 = 2

// Vanilla's own condition for a 'ColorPicker' row.
public func CCUI_UsesColorPicker(info: ref<gameuiCharacterCustomizationInfo>) -> Bool {
    let appearance = info as gameuiAppearanceInfo;
    return IsDefined(appearance) && appearance.useThumbnails;
}

public func CCUI_GetsGrid(usesColorPicker: Bool, count: Int32) -> Bool {
    return !usesColorPicker && count >= CCUI_MinGridEntries();
}

// What tells one row from another: its uiSlot, as in vanilla (UpdateOption finds a row by it),
// or the option's internal name for a row without one. Favorites are stored under it.
public func CCUI_RowKey(uiSlot: CName, name: CName) -> CName {
    return IsNameValid(uiSlot) ? uiSlot : name;
}

public func CCUI_RowKeyOf(info: ref<gameuiCharacterCustomizationInfo>) -> CName {
    return IsDefined(info) ? CCUI_RowKey(info.uiSlot, info.name) : n"None";
}

// Whether a row may take `key`: not while another row (another internal name) with a grid
// holds it. `keys` and `names` are the rows that already have a grid. A row that can't be
// told apart stays vanilla.
public func CCUI_KeyIsFree(keys: array<CName>, names: array<CName>, key: CName, name: CName) -> Bool {
    let i = 0;
    while i < ArraySize(keys) && i < ArraySize(names) {
        if Equals(keys[i], key) && NotEquals(names[i], name) {
            return false;
        }
        i += 1;
    }
    return true;
}

// For the debug log.
public func CCUI_KindName(info: ref<gameuiCharacterCustomizationInfo>) -> String {
    if CCUI_UsesColorPicker(info) {
        return "color";
    }
    if IsDefined(info as gameuiSwitcherInfo) {
        return "switcher";
    }
    if IsDefined(info as gameuiMorphInfo) {
        return "morph";
    }
    if IsDefined(info as gameuiAppearanceInfo) {
        return "appearance";
    }
    return "unknown";
}

public func CCUI_EntryCount(info: ref<gameuiCharacterCustomizationInfo>) -> Int32 {
    let switcher = info as gameuiSwitcherInfo;
    if IsDefined(switcher) {
        return ArraySize(switcher.options);
    }
    let morph = info as gameuiMorphInfo;
    if IsDefined(morph) {
        return ArraySize(morph.morphNames);
    }
    let appearance = info as gameuiAppearanceInfo;
    if IsDefined(appearance) {
        return ArraySize(appearance.definitions);
    }
    return 0;
}

// Internal name, stable across mod list changes (e.g. "wingdeer_bonnie_wa", "h_nose_03").
public func CCUI_EntryName(info: ref<gameuiCharacterCustomizationInfo>, i: Int32) -> CName {
    let switcher = info as gameuiSwitcherInfo;
    if IsDefined(switcher) && i >= 0 && i < ArraySize(switcher.options) {
        let names = switcher.options[i].names;
        return ArraySize(names) > 0 ? names[0] : StringToName(switcher.options[i].localizedName);
    }
    let morph = info as gameuiMorphInfo;
    if IsDefined(morph) && i >= 0 && i < ArraySize(morph.morphNames) {
        return morph.morphNames[i].morphName;
    }
    let appearance = info as gameuiAppearanceInfo;
    if IsDefined(appearance) && i >= 0 && i < ArraySize(appearance.definitions) {
        return appearance.definitions[i].name;
    }
    return n"None";
}

// Display label, the same text the vanilla row shows.
public func CCUI_EntryLabel(info: ref<gameuiCharacterCustomizationInfo>, i: Int32) -> String {
    let raw = "";
    let switcher = info as gameuiSwitcherInfo;
    let morph = info as gameuiMorphInfo;
    let appearance = info as gameuiAppearanceInfo;
    if IsDefined(switcher) && i >= 0 && i < ArraySize(switcher.options) {
        raw = switcher.options[i].localizedName;
    } else if IsDefined(morph) && i >= 0 && i < ArraySize(morph.morphNames) {
        raw = morph.morphNames[i].localizedName;
    } else if IsDefined(appearance) && i >= 0 && i < ArraySize(appearance.definitions) {
        raw = appearance.definitions[i].localizedName;
    }
    let label = GetLocalizedText(raw);
    if StrLen(label) == 0 {
        label = raw;
    }
    if StrLen(label) == 0 {
        label = NameToString(CCUI_EntryName(info, i));
    }
    return label;
}

// Favorites are namespaced per row: "<row key>:<internal name>" (the row key is the uiSlot
// wherever there is one, so favorites saved by earlier versions keep their keys).
public func CCUI_FavoriteKey(info: ref<gameuiCharacterCustomizationInfo>, i: Int32) -> CName {
    let name = CCUI_EntryName(info, i);
    if !IsNameValid(name) {
        return n"None";
    }
    return StringToName(NameToString(CCUI_RowKeyOf(info)) + ":" + NameToString(name));
}

// Grid title, e.g. "NOSE"; falls back to the option's internal name.
public func CCUI_Title(info: ref<gameuiCharacterCustomizationInfo>) -> String {
    let title = GetLocalizedText(info.localizedName);
    if StrLen(title) == 0 {
        title = NameToString(info.name);
    }
    return StrUpper(title);
}

// Whether entry `index` can be picked on a row with `count` entries. A row with a single entry
// has nothing to choose (vanilla shows it as unavailable).
public func CCUI_CanSelect(index: Int32, count: Int32) -> Bool {
    return count > 1 && index >= 0 && index < count;
}

// The entry a grid marks as current: what its row shows, since that's what the player sees and
// what ◁ ▷ step from; the option's own index only when the row has none.
public func CCUI_CurrentIndex(rowIndex: Int32, optionIndex: Int32, count: Int32) -> Int32 {
    if rowIndex >= 0 && rowIndex < count {
        return rowIndex;
    }
    if optionIndex >= 0 && optionIndex < count {
        return optionIndex;
    }
    return -1;
}

// Whether the camera is held on a grid's view: only while the grid is open and its row has one.
public func CCUI_HoldsCamera(open: Bool, slot: CName) -> Bool {
    return open && IsNameValid(slot);
}

// Whether a view the camera goes to (or is asked to go to) is away from the held one. A view
// with no name says nothing about where the camera is.
public func CCUI_IsStrayCamera(open: Bool, held: CName, slot: CName) -> Bool {
    return CCUI_HoldsCamera(open, held) && IsNameValid(slot) && !Equals(slot, held);
}

// How many times the grid puts the camera back per pick before it lets something else win.
public func CCUI_MaxCameraFixes() -> Int32 = 3

// Whether the grid puts the camera back after it went to a view: a stray one, under the limit.
public func CCUI_CorrectsCamera(open: Bool, held: CName, slot: CName, fixes: Int32) -> Bool {
    return CCUI_IsStrayCamera(open, held, slot) && fixes < CCUI_MaxCameraFixes();
}
