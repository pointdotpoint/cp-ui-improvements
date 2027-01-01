// The search bar above the options list: type "hair" and only the hair rows stay.
//   Rows are hidden, never taken out or moved: vanilla finds them by their position in the list
//   (RefreshList, UpdateVoiceOverWidget). The bar itself isn't in the list for the same reason.
//   Script runs when the player clicks the bar and when its text changes, and at no other time.
// The bar is built from the frame of the rows' own ◁ ▷ cells ('Right' in
// base\gameplay\gui\fullscreen\main_menu\character_creation_step_2.inkwidget).
module CPUIImprovements.CharacterCreator
import Codeware.UI.*
import Codeware.UI.TextInput.TextFlow

// The bar's height and its gap to the list, which moves down by both.
public func CCUI_SearchBarHeight() -> Float = 90.0
public func CCUI_SearchBarGap() -> Float = 20.0

// The bar's distance to the list area's right edge, so that it's in line with the rows. A row's
// frame is a picture that starts 22 units into the row; its visible line starts 10 further in and
// is 913 wide, like the bar. Right of the row there's the rest of the scroll area and the slider.
// 175 on patch 2.31, 165 on 2.5 and 2.51.
public func CCUI_SearchBarRight(sliderWidth: Float, scrollWidth: Float, scrollRight: Float, listLeft: Float) -> Float {
    return sliderWidth + scrollRight + scrollWidth - listLeft - 945.0;
}

// ---- matching ----

// Letters that count as a plain one: "a àá" means à and á are found by a. Lower case only.
public func CCUI_FoldTable() -> array<String> {
    return [
        "a àáâãäåāăą", "ae æ", "c çćč", "d ďđ", "e èéêëēęěė", "g ğ", "i ìíîïīįı", "l łľĺ", "n ñńňņ",
        "o òóôõöøő", "oe œ", "r ŕř", "s śšşș", "ss ß", "t ťţț", "u ùúûüůűū", "y ýÿ", "z źżž", "е ё"
    ];
}

// The table as letter, plain letter, letter, plain letter, ...
public func CCUI_FoldPairs() -> array<String> {
    let pairs: array<String>;
    for group in CCUI_FoldTable() {
        let plain = StrBeforeFirst(group, " ");
        let letters = StrAfterFirst(group, " ");
        let count = UTF8StrLen(letters);
        let i = 0;
        while i < count {
            ArrayPush(pairs, UTF8StrMid(letters, i, 1));
            ArrayPush(pairs, plain);
            i += 1;
        }
    }
    return pairs;
}

// Every word has to be somewhere in the text, also inside another word.
public func CCUI_HasWords(text: String, words: script_ref<array<String>>) -> Bool {
    let i = 0;
    while i < ArraySize(Deref(words)) {
        if StrLen(Deref(words)[i]) > 0 && StrFindFirst(text, Deref(words)[i]) < 0 {
            return false;
        }
        i += 1;
    }
    return true;
}

// ---- the bar ----

public class CCUISearchBar extends TextInput {
    private let m_fill: wref<inkImage>;
    private let m_activeFrame: wref<inkImage>;
    private let m_clearBtn: wref<inkCanvas>;
    private let m_noMatch: wref<inkText>;
    private let m_repeating: Bool;

    public static func Create() -> ref<CCUISearchBar> {
        let self = new CCUISearchBar();
        self.CreateInstance();
        return self;
    }

    protected func CreateWidgets() {
        super.CreateWidgets();
        let height = CCUI_SearchBarHeight();
        let fontSize = 50;
        this.m_root.SetName(n"ccuiSearchBar");
        this.m_root.SetSize(Vector2(913.0, height));
        // Text from the row names' left edge, up to the X.
        this.m_wrapper.SetMargin(inkMargin(30.0, (height - Cast<Float>(fontSize)) / 2.0 - 1.0, 90.0, 0.0));
        this.m_text.SetFontSize(fontSize);
        this.m_text.SetLetterCase(textLetterCase.UpperCase);
        this.m_text.SetMaxLength(40);
        let text = this.m_text.GetRootWidget() as inkText;
        if IsDefined(text) {
            text.SetFontStyle(n"Medium");
        }

        let back = new inkCanvas();
        back.SetName(n"back");
        back.SetAnchor(inkEAnchor.Fill);
        back.Reparent(this.m_root, 0);
        // The rows' red (their picture is see-through, tinted MainColors.Red), as strong as theirs.
        this.m_fill = this.AddCell(back, n"cell_bg");
        this.AddCell(back, n"cell_fg").SetOpacity(0.15);
        this.m_activeFrame = this.AddCell(back, n"cell_fg");

        let clearBtn = new inkCanvas();
        clearBtn.SetName(n"ccuiClear");
        clearBtn.SetAnchor(inkEAnchor.TopRight);
        clearBtn.SetAnchorPoint(Vector2(1.0, 0.0));
        clearBtn.SetSize(Vector2(height, height));
        clearBtn.SetInteractive(true);
        clearBtn.SetVisible(false);
        let hit = new inkRectangle();
        hit.SetAnchor(inkEAnchor.Fill);
        hit.SetOpacity(0.01);
        hit.Reparent(clearBtn);
        let x = CCUI_MakeText("X", 46, n"Medium", CCUI_Red());
        x.SetAnchor(inkEAnchor.Centered);
        x.SetAnchorPoint(Vector2(0.5, 0.5));
        x.Reparent(clearBtn);
        clearBtn.RegisterToCallback(n"OnRelease", this, n"OnClearRelease");
        clearBtn.RegisterToCallback(n"OnHoverOver", this, n"OnClearHoverOver");
        clearBtn.RegisterToCallback(n"OnHoverOut", this, n"OnClearHoverOut");
        clearBtn.Reparent(this.m_root);
        this.m_clearBtn = clearBtn;

        // Below the bar, where the first row would be.
        let noMatch = CCUI_MakeText("", 46, n"Medium", CCUI_Red());
        noMatch.SetName(n"ccuiNoMatch");
        noMatch.SetAnchor(inkEAnchor.TopLeft);
        noMatch.SetMargin(inkMargin(30.0, height + 50.0, 0.0, 0.0));
        noMatch.SetVisible(false);
        noMatch.Reparent(this.m_root);
        this.m_noMatch = noMatch;
    }

    private func AddCell(parent: ref<inkCompoundWidget>, part: CName) -> ref<inkImage> {
        let image = new inkImage();
        image.SetAtlasResource(r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas");
        image.SetTexturePart(part);
        image.SetStyle(r"base\\gameplay\\gui\\common\\main_colors.inkstyle");
        image.BindProperty(n"tintColor", n"MainColors.Red");
        image.SetNineSliceScale(true);
        image.SetAnchor(inkEAnchor.Fill);
        image.Reparent(parent);
        return image;
    }

    protected func ApplyHoveredState() {
        this.m_fill.SetOpacity(this.m_isHovered || this.m_isFocused ? 0.04 : 0.02);
    }

    protected func ApplyFocusedState() {
        this.ApplyHoveredState();
        this.m_activeFrame.SetVisible(this.m_isFocused);
    }

    // Codeware draws the placeholder at 0.15, hardly readable on this red.
    protected func UpdateLayout() {
        super.UpdateLayout();
        if this.m_text.IsEmpty() {
            this.m_text.GetRootWidget().SetOpacity(0.55);
        }
    }

    // Codeware's repeat timer for a held key calls script 60 times a second for as long as the
    // box exists. Here it runs only while a key is down.
    protected func RegisterHoldTick() {}

    private func RepeatWhile(held: Bool) {
        if Equals(this.m_repeating, held) {
            return;
        }
        this.m_repeating = held;
        if held {
            super.RegisterHoldTick();
        } else {
            this.m_holdTickProxy.Stop();
        }
    }

    protected cb func OnInputKey(event: ref<inkKeyInputEvent>) {
        super.OnInputKey(event);
        this.RepeatWhile(IsDefined(this.m_lastInputEvent));
    }

    protected cb func OnFocusLost(event: ref<inkEvent>) {
        super.OnFocusLost(event);
        this.RepeatWhile(false);
    }

    // Codeware clears the text on R ("unequip_item") with the pointer on the box.
    protected cb func OnReleaseKey(event: ref<inkPointerEvent>) {
        if !event.IsAction(n"unequip_item") {
            super.OnReleaseKey(event);
        }
    }

    // The X takes its click even while the box isn't in use.
    protected cb func OnClearRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) || CCUI_IsHeldBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            this.CallCustomCallback(n"OnClear");
            e.Handle();
        }
        return true;
    }

    protected cb func OnClearHoverOver(e: ref<inkPointerEvent>) -> Bool {
        CCUI_SetTint(this.m_clearBtn, CCUI_ActiveRed());
        return false;
    }

    protected cb func OnClearHoverOut(e: ref<inkPointerEvent>) -> Bool {
        CCUI_SetTint(this.m_clearBtn, CCUI_Red());
        return false;
    }

    // What goes with the text: the X, and the line that says nothing matches.
    public func ShowResult(hasText: Bool, nothing: Bool, text: String) {
        this.m_clearBtn.SetVisible(hasText);
        this.m_noMatch.SetVisible(nothing);
        if nothing {
            this.m_noMatch.SetText(s"No matches for \"\(text)\"");
        }
    }
}

// ---- the search ----

public class CCUIOptionSearch extends IScriptable {
    private let m_menu: wref<characterCreationBodyMorphMenu>;
    private let m_list: wref<inkCompoundWidget>;
    private let m_bar: ref<CCUISearchBar>;
    private let m_focus: ref<CCUISearchFocus>;
    private let m_foldPairs: array<String>;
    // The rows' texts as last read, before lower case and accents: the source of m_names.
    private let m_all: String;
    // The bar's text as last applied.
    private let m_text: String;
    // The rows that were visible when they were read, what each is found by, and whether it
    // shows; same order. m_count: how many children the list had.
    private let m_rows: array<wref<inkWidget>>;
    private let m_names: array<String>;
    private let m_shown: array<Bool>;
    private let m_count: Int32;

    // Puts the bar where the list starts and moves the list down. The list is left as it is if
    // the menu isn't built as expected (another mod's version of the widget file).
    public static func Create(menu: ref<characterCreationBodyMorphMenu>, list: wref<inkCompoundWidget>, slider: wref<inkWidget>) -> ref<CCUIOptionSearch> {
        let wrapper: wref<inkWidget>;
        let area: wref<inkCompoundWidget>;
        if IsDefined(slider) {
            wrapper = slider.GetParentWidget();
        }
        if IsDefined(wrapper) {
            area = wrapper.GetParentWidget() as inkCompoundWidget;
        }
        if !IsDefined(area) || !IsDefined(list) || !CCUI_IsInside(list, wrapper) {
            CCUI_Info("no search bar: the options list isn't where the game puts it");
            return null;
        }
        let self = new CCUIOptionSearch();
        self.m_menu = menu;
        self.m_list = list;
        self.m_foldPairs = CCUI_FoldPairs();

        let bar = CCUISearchBar.Create();
        let hint = GetLocalizedText("UI-Modio-FiltersSorting-Search");
        bar.SetDefaultText(StrLen(hint) == 0 || StrBeginsWith(hint, "UI-") ? "SEARCH" : hint);
        let root = bar.GetRootWidget();
        let margin = wrapper.GetMargin();
        root.SetAnchor(inkEAnchor.TopRight);
        root.SetAnchorPoint(Vector2(1.0, 0.0));
        let scroll = list.GetParentWidget();
        let scrollMargin = scroll.GetMargin();
        let listMargin = list.GetChildMargin();
        let right = CCUI_SearchBarRight(slider.GetWidth(), scroll.GetWidth(), scrollMargin.right, listMargin.left);
        root.SetMargin(inkMargin(0.0, margin.top, right, 0.0));
        // Last in the area: the game's animations may find their widgets by position.
        bar.Reparent(area, menu);
        bar.RegisterToCallback(n"OnInput", self, n"OnInput");
        bar.RegisterToCallback(n"OnClear", self, n"OnClear");
        root.RegisterToCallback(n"OnRelease", self, n"OnBarRelease");
        self.m_bar = bar;
        self.m_focus = CCUISearchFocus.Create(menu, bar, root);

        // The slider's height is the list's visible height, so the lower edge stays.
        let room = CCUI_SearchBarHeight() + CCUI_SearchBarGap();
        wrapper.SetMargin(inkMargin(margin.left, margin.top + room, margin.right, margin.bottom));
        slider.SetHeight(slider.GetHeight() - room);
        // A short list hides the slider; without this the rows would move right into its place.
        slider.SetAffectsLayoutWhenHidden(true);
        return self;
    }

    public func Focus() -> ref<CCUISearchFocus> = this.m_focus

    // Hidden while the game's color picker is up: its title is at the same height.
    public func SetVisible(visible: Bool) {
        if !visible {
            this.m_focus.Leave();
        }
        this.m_bar.GetRootWidget().SetVisible(visible);
    }

    protected cb func OnBarRelease(e: ref<inkPointerEvent>) -> Bool {
        // Handled: the X's click, or a typed key that arrives as one.
        if e.IsHandled() || !e.IsAction(n"click") || this.m_menu.CCUI_IsInputOff() {
            return false;
        }
        if !this.m_focus.IsTyping() {
            // Read here, so that a key only has to compare. The rows' options may have changed
            // since the last time.
            this.ReadRows();
            this.Filter();
        }
        this.m_focus.Enter();
        e.Handle();
        return true;
    }

    protected cb func OnClear(widget: wref<inkWidget>) -> Bool {
        if !this.m_menu.CCUI_IsInputOff() {
            this.m_bar.SetText("");
        }
        return true;
    }

    // Codeware also calls this without a change (once per letter it measures).
    protected cb func OnInput(widget: wref<inkWidget>) -> Bool {
        let text = this.m_bar.GetText();
        if Equals(text, this.m_text) {
            return false;
        }
        this.m_text = text;
        if this.m_count != this.m_list.GetNumChildren() {
            this.ReadRows();
        }
        this.Filter();
        this.m_menu.CCUI_ScrollToTop();
        return true;
    }

    // The menu built its list anew: the text in the bar applies to the new rows.
    public func OnRebuilt() {
        ArrayClear(this.m_rows);
        ArrayClear(this.m_names);
        ArrayClear(this.m_shown);
        this.m_count = 0;
        if StrLen(this.m_text) > 0 {
            this.ReadRows();
            this.Filter();
        }
    }

    // `text` in lower case, with plain letters for the accented ones.
    private func Fold(text: String) -> String {
        // StrLen counts bytes: as many as letters means no accents, and nothing to replace.
        if StrLen(text) == UTF8StrLen(text) {
            return text;
        }
        let i = 0;
        while i < ArraySize(this.m_foldPairs) {
            text = StrReplaceAll(text, this.m_foldPairs[i], this.m_foldPairs[i + 1]);
            i += 2;
        }
        return text;
    }

    private func ReadRows() {
        // The rows hidden by the search show again first (Filter hides them within the same
        // frame): whatever is hidden after that was hidden by another mod and isn't touched.
        let i = 0;
        while i < ArraySize(this.m_rows) {
            if !this.m_shown[i] && IsDefined(this.m_rows[i]) {
                this.m_rows[i].SetVisible(true);
            }
            i += 1;
        }
        ArrayClear(this.m_rows);
        ArrayClear(this.m_shown);
        this.m_count = this.m_list.GetNumChildren();
        // One text for all rows, a line each: UTF8StrLower costs about 0.1 ms a call, whatever
        // the length.
        let all = "";
        i = 0;
        while i < this.m_count {
            let row = this.m_list.GetWidgetByIndex(i);
            if row.IsVisible() {
                if ArraySize(this.m_rows) > 0 {
                    all += "\n";
                }
                all += StrReplaceAll(CCUI_SearchText(row), "\n", " ");
                ArrayPush(this.m_rows, row);
                ArrayPush(this.m_shown, true);
            }
            i += 1;
        }
        // Mostly the rows are what they were at the last click.
        if NotEquals(all, this.m_all) || ArraySize(this.m_names) == 0 {
            this.m_all = all;
            this.m_names = StrSplit(this.Fold(UTF8StrLower(all)), "\n", true);
        }
    }

    private func Filter() {
        let lower = UTF8StrLower(this.m_text);
        let words = StrSplit(this.Fold(lower), " ");
        let count = Min(ArraySize(this.m_rows), ArraySize(this.m_names));
        let found = 0;
        let i = 0;
        while i < count {
            let show = CCUI_HasWords(this.m_names[i], words);
            if show {
                found += 1;
            }
            if NotEquals(show, this.m_shown[i]) && IsDefined(this.m_rows[i]) {
                this.m_shown[i] = show;
                this.m_rows[i].SetVisible(show);
                if !show {
                    this.m_menu.CCUI_DropHover(this.m_rows[i]);
                }
            }
            i += 1;
        }
        this.m_bar.ShowResult(StrLen(this.m_text) > 0, count > 0 && found == 0, CCUI_Trim(lower));
        if CCUI_DebugLogging() {
            CCUI_Log(s"search \"\(lower)\": \(found) of \(count) rows");
        }
    }
}

// What a row is found by: the name it shows, then the game's internal names. Those are English in
// every language and also tell apart modded rows that only show "OFF".
public func CCUI_SearchText(row: wref<inkWidget>) -> String {
    let controller = row.GetController();
    let selector = controller as characterCreationBodyMorphOption;
    let color = controller as characterCreationBodyMorphColorOption;
    let option: wref<CharacterCustomizationOption>;
    if IsDefined(selector) {
        option = selector.GetSelectorOption();
    } else if IsDefined(color) {
        option = color.GetColorPickerOption();
    }
    if IsDefined(option) && IsDefined(option.info) {
        let label = GetLocalizedText(option.info.localizedName);
        if StrLen(label) == 0 {
            label = option.info.localizedName;
        }
        return s"\(label) \(NameToString(option.info.uiSlot)) \(NameToString(option.info.name))";
    }
    if IsDefined(controller as characterCreationVoiceOverSwitcher) {
        return GetLocalizedText("LocKey#23208") + " voice_tone";
    }
    return NameToString(row.GetName());
}

// ---- menu hooks ----

@addField(characterCreationBodyMorphMenu)
private let m_ccuiSearch: ref<CCUIOptionSearch>;

// From InitializeList (MenuHooks.reds), after the rows are there.
@addMethod(characterCreationBodyMorphMenu)
private func CCUI_UpdateSearch() {
    if IsDefined(this.m_ccuiSearch) {
        this.m_ccuiSearch.OnRebuilt();
    } else {
        this.m_ccuiSearch = CCUIOptionSearch.Create(this, inkWidgetRef.Get(this.m_optionsList) as inkCompoundWidget,
            inkWidgetRef.Get(this.m_slider));
    }
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_IsInputOff() -> Bool {
    return this.m_inputDisabled;
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_ScrollToTop() {
    if IsDefined(this.m_scrollController) {
        this.m_scrollController.SetScrollPosition(0.0);
    }
}

// A row was hidden under the pointer. Vanilla would keep F off while its ◁ / ▷ counts as hovered
// (IsOptionHoveredOver), and the pad's A would open its grid.
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_DropHover(row: wref<inkWidget>) {
    let option = row.GetController() as CharacterCreationBodyMorphBaseOption;
    let selector = row.GetController() as characterCreationBodyMorphOption;
    if IsDefined(option) {
        option.CCUI_ClearHover();
    }
    if IsDefined(selector) && this.m_ccuiHoveredRow == selector {
        this.m_ccuiHoveredRow = null;
    }
}

@addMethod(CharacterCreationBodyMorphBaseOption)
public func CCUI_ClearHover() {
    this.m_isPrevOrNextBtnHoveredOver = false;
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnColorPickerTriggered(widget: wref<inkWidget>) -> Bool {
    // Before the game switches the menu's input off for the picker: V's preview gets its input
    // back as the menu's is then, and the game doesn't touch it after the picker. A mouse click
    // has left the bar already, the controller's A hasn't.
    if IsDefined(this.m_ccuiSearch) {
        this.m_ccuiSearch.Focus().Leave();
    }
    let result = wrappedMethod(widget);
    if IsDefined(this.m_ccuiSearch) && inkWidgetRef.IsVisible(this.m_colorPicker) {
        this.m_ccuiSearch.SetVisible(false);
    }
    return result;
}

@wrapMethod(characterCreationBodyMorphMenu)
public final func HideColorPicker(index: Int32) -> Void {
    wrappedMethod(index);
    if IsDefined(this.m_ccuiSearch) && !inkWidgetRef.IsVisible(this.m_colorPicker) {
        this.m_ccuiSearch.SetVisible(true);
    }
}

// R typed in the bar with the pointer on RANDOMIZE: that button doesn't look whether the key was
// already handled.
@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnRandomize(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) || e.IsAction(n"character_preview_randomize") && IsDefined(this.m_ccuiSearch) && this.m_ccuiSearch.Focus().IsTyping() {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnUninitialize() -> Bool {
    if IsDefined(this.m_ccuiSearch) {
        this.m_ccuiSearch.Focus().Detach();
    }
    if IsDefined(this.m_ccuiOverlay) {
        this.m_ccuiOverlay.SearchFocus().Detach();
    }
    return wrappedMethod();
}
