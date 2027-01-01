// TEST ONLY, never packaged or shipped (scripts/package.sh takes the mod's own folder only).
// F56's launch copies this to r6/scripts/ccui_f56_probe/ and takes it out again. It reads the
// open appearance menu for cet/init.lua, so that every name in it is checked by the compiler.
import Codeware.UI.*
import CPUIImprovements.CharacterCreator.*

@addMethod(characterCreationBodyMorphOption)
public func CCUIF56_Part(what: String) -> wref<inkWidget> {
    switch what {
        case "next": return inkWidgetRef.Get(this.m_selectorNextBtn);
        case "prev": return inkWidgetRef.Get(this.m_selectorPrevBtn);
        case "hint": return inkWidgetRef.Get(this.m_optionSwitchHint);
    }
    return null;
}

@addMethod(characterCreationBodyMorphOption)
public func CCUIF56_GridHovered() -> Bool = this.m_ccuiGridHovered

@addMethod(characterCreationBodyMorphColorOption)
public func CCUIF56_Part(what: String) -> wref<inkWidget> {
    switch what {
        case "next": return inkWidgetRef.Get(this.m_selectorNextBtn);
        case "prev": return inkWidgetRef.Get(this.m_selectorPrevBtn);
        case "color": return inkWidgetRef.Get(this.m_colorPickerBtn);
        case "hint": return inkWidgetRef.Get(this.m_optionSwitchHint);
    }
    return null;
}

@addMethod(characterCreationVoiceOverSwitcher)
public func CCUIF56_Part(what: String) -> wref<inkWidget> {
    switch what {
        case "next": return inkWidgetRef.Get(this.m_selectorNextBtn);
        case "prev": return inkWidgetRef.Get(this.m_selectorPrevBtn);
        case "hint": return inkWidgetRef.Get(this.m_optionSwitchHint);
    }
    return null;
}

@addMethod(characterCreationVoiceOverSwitcher)
public func CCUIF56_Value() -> Int32 = this.m_isMale ? 1 : 0

@addMethod(inkPreviewGameController)
public func CCUIF56_InputOff() -> Bool = this.m_inputDisabled

// NEXT, lit by the game itself while the pointer is on it.
@addField(characterCreationBodyMorphMenu)
private let m_f56Next: Bool;

@addMethod(characterCreationBodyMorphMenu)
public func CCUIF56_NextHovered() -> Bool = this.m_f56Next

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnHoverOverNextPageBtn(e: ref<inkPointerEvent>) -> Bool {
    this.m_f56Next = true;
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnHoverOutNextPageBtn(e: ref<inkPointerEvent>) -> Bool {
    this.m_f56Next = false;
    return wrappedMethod(e);
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUIF56_State() -> String {
    let search = this.m_ccuiSearch;
    let grid = this.m_ccuiOverlay;
    let bar = search.m_bar;
    let root = bar.GetRootCompoundWidget();
    let preview = this.GetCharacterCustomizationSystem().GetPuppetPreviewGameController();
    let yaw = 0.0;
    if IsDefined(preview.GetGamePuppet()) {
        yaw = preview.GetGamePuppet().GetWorldYaw();
    }
    return s"text=\(bar.GetText());typing=\(search.Focus().IsTyping());focused=\(bar.IsFocused());barvisible=\(root.IsVisible())"
        + s";barhovered=\(bar.IsHovered());repeat=\(bar.m_repeating);clear=\(root.GetWidget(n"ccuiClear").IsVisible());clearhovered=\(root.GetWidget(n"ccuiClear").IsVisible() && CCUI_SameColor(root.GetWidget(n"ccuiClear").GetTintColor(), CCUI_ActiveRed()))"
        + s";nomatch=\(root.GetWidget(n"ccuiNoMatch").IsVisible());grid=\(this.CCUI_IsOpen())"
        + s";gridtext=\(grid.m_searchInput.GetText());gridtyping=\(grid.SearchFocus().IsTyping());gridhovered=\(grid.m_searchInput.IsHovered())"
        + s";picker=\(inkWidgetRef.IsVisible(this.m_colorPicker));question=\(inkWidgetRef.IsVisible(this.m_backConfirmation))"
        + s";nexthovered=\(this.m_f56Next);randomize=\(inkWidgetRef.IsVisible(this.m_randomize));inputoff=\(this.m_inputDisabled);previewoff=\(preview.CCUIF56_InputOff())"
        + s";yaw=\(yaw);scroll=\(this.m_scrollController.GetScrollPosition());pad=\(CCUIPadInput.Get().m_padSeen)";
}

// One row a line: position, internal name, kind, value, visible, hint (= the row is hovered), its
// ◁ / ▷ hovered, its ▦ hovered, minimized.
@addMethod(characterCreationBodyMorphMenu)
public func CCUIF56_Rows() -> String {
    let all = "";
    let list = inkWidgetRef.Get(this.m_optionsList) as inkCompoundWidget;
    let i = 0;
    while i < list.GetNumChildren() {
        let row = list.GetWidgetByIndex(i);
        let selector = row.GetController() as characterCreationBodyMorphOption;
        let color = row.GetController() as characterCreationBodyMorphColorOption;
        let voice = row.GetController() as characterCreationVoiceOverSwitcher;
        let base = row.GetController() as CharacterCreationBodyMorphBaseOption;
        let name = "?";
        let kind = "other";
        let value = -1;
        let grid = false;
        if IsDefined(selector) {
            kind = this.CCUIF56_HasGrid(row) ? "grid" : "plain";
            value = selector.CCUI_SelectedIndex();
            grid = selector.CCUIF56_GridHovered();
            if IsDefined(selector.GetSelectorOption()) {
                name = NameToString(selector.GetSelectorOption().info.uiSlot);
            }
        } else if IsDefined(color) {
            kind = "color";
            value = Cast<Int32>(color.GetColorIndex());
            if IsDefined(color.GetColorPickerOption()) {
                name = NameToString(color.GetColorPickerOption().info.uiSlot);
            }
        } else if IsDefined(voice) {
            kind = "voice";
            name = "voice_tone";
            value = voice.CCUIF56_Value();
        }
        let hint = this.CCUIF56_RowPart(row, "hint");
        let small = false;
        for collapser in this.m_ccuiRows {
            if collapser.IsFor(row) {
                small = collapser.m_collapsed;
            }
        }
        // What the pointer is really on; the game tells late, so a click before that misses.
        let over = "-";
        let swatch = this.CCUIF56_RowPart(row, "color");
        let toggle = this.CCUIF56_RowPart(row, "toggle");
        if IsDefined(swatch) && Equals(swatch.GetState(), n"Hover") {
            over = "color";
        }
        if IsDefined(toggle) && CCUI_SameColor(toggle.GetTintColor(), CCUI_ActiveRed()) {
            over = "toggle";
        }
        all += s"\(i);\(name);\(kind);\(value);\(row.IsVisible());\(IsDefined(hint) && hint.IsVisible())"
            + s";\(IsDefined(base) && base.IsPrevOrNextBtnHoveredOver());\(grid);\(small);\(over)\n";
        i += 1;
    }
    return all;
}

@addMethod(characterCreationBodyMorphMenu)
private func CCUIF56_HasGrid(row: wref<inkWidget>) -> Bool {
    let btn = (row as inkCompoundWidget).GetWidget(n"ccuiGridButton");
    return IsDefined(btn) && btn.IsVisible();
}

@addMethod(characterCreationBodyMorphMenu)
private func CCUIF56_RowPart(row: wref<inkWidget>, what: String) -> wref<inkWidget> {
    let selector = row.GetController() as characterCreationBodyMorphOption;
    let color = row.GetController() as characterCreationBodyMorphColorOption;
    let voice = row.GetController() as characterCreationVoiceOverSwitcher;
    if Equals(what, "row") {
        return row;
    }
    if Equals(what, "frame") {
        return (row as inkCompoundWidget).GetWidget(n"selector");
    }
    if Equals(what, "grid") {
        return (row as inkCompoundWidget).GetWidget(n"ccuiGridButton");
    }
    if Equals(what, "toggle") {
        return (row as inkCompoundWidget).GetWidget(n"ccuiToggle");
    }
    if IsDefined(selector) {
        return selector.CCUIF56_Part(what);
    }
    if IsDefined(color) {
        return color.CCUIF56_Part(what);
    }
    if IsDefined(voice) {
        return voice.CCUIF56_Part(what);
    }
    return null;
}

// Left and top in pixels of the screen, then width and height in 4K units: that is how the game gives them.
@addMethod(characterCreationBodyMorphMenu)
public func CCUIF56_Where(what: String, index: Int32) -> String {
    let w: wref<inkWidget>;
    let bar = this.m_ccuiSearch.m_bar.GetRootCompoundWidget();
    switch what {
        case "bar": w = bar; break;
        case "clear": w = bar.GetWidget(n"ccuiClear"); break;
        case "finish": w = inkWidgetRef.Get(this.m_nextPageHitArea); break;
        case "randomize": w = inkWidgetRef.Get(this.m_randomize); break;
        case "gridbox": w = this.m_ccuiOverlay.m_searchInput.GetRootWidget(); break;
        default:
            w = this.CCUIF56_RowPart((inkWidgetRef.Get(this.m_optionsList) as inkCompoundWidget).GetWidgetByIndex(index), what);
    }
    if !IsDefined(w) {
        return "none";
    }
    let a = WidgetUtils.LocalToGlobal(w, Vector2(0.0, 0.0));
    // A hidden hit area has no desired size, a picture that fits its texture no size of its own.
    let size = w.GetDesiredSize();
    if size.X < 1.0 || size.Y < 1.0 {
        size = w.GetSize();
    }
    return s"\(a.X) \(a.Y) \(size.X) \(size.Y)";
}

// ---- the color picker's button, with KeyGuard's wrap and without it ----

@addMethod(characterCreationBodyMorphOptionColorPickerButton)
public func CCUIF56_Guard(on: Bool) {
    let root = this.GetRootWidget();
    root.UnregisterFromCallback(n"OnRelease", this, n"OnTrigger");
    root.UnregisterFromCallback(n"OnRelease", this, n"CCUIF56_OnTrigger");
    root.RegisterToCallback(n"OnRelease", this, on ? n"OnTrigger" : n"CCUIF56_OnTrigger");
}

// The game's own OnTrigger, line for line: no mod's wrap is around this one.
@addMethod(characterCreationBodyMorphOptionColorPickerButton)
protected cb func CCUIF56_OnTrigger(e: ref<inkPointerEvent>) -> Bool {
    let was = this.m_isTriggered;
    if e.IsAction(n"click") || e.IsAction(n"tap") {
        this.Trigger(!this.m_isTriggered);
        CCUIF56Probe.Get().Note(s"button: handled \(e.IsHandled()) \(was)>\(this.m_isTriggered)");
        this.CallCustomCallback(n"OnTriggered");
    }
}

@wrapMethod(characterCreationBodyMorphOptionColorPickerButton)
protected cb func OnTrigger(e: ref<inkPointerEvent>) -> Bool {
    let was = this.m_isTriggered;
    let held = CCUI_IsHeldBack(e);
    let handled = e.IsHandled();
    let result = wrappedMethod(e);
    if e.IsAction(n"click") || e.IsAction(n"tap") {
        CCUIF56Probe.Get().Note(s"button: handled \(handled) heldback \(held) \(was)>\(this.m_isTriggered)");
    }
    return result;
}

@addMethod(characterCreationBodyMorphColorOption)
public func CCUIF56_Button() -> ref<characterCreationBodyMorphOptionColorPickerButton> {
    return inkWidgetRef.GetController(this.m_colorPickerBtn) as characterCreationBodyMorphOptionColorPickerButton;
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUIF56_Guard(on: Bool, index: Int32) -> Bool {
    let row = (inkWidgetRef.Get(this.m_optionsList) as inkCompoundWidget).GetWidgetByIndex(index);
    let color = row.GetController() as characterCreationBodyMorphColorOption;
    if !IsDefined(color) || !IsDefined(color.CCUIF56_Button()) {
        return false;
    }
    color.CCUIF56_Button().CCUIF56_Guard(on);
    return true;
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnColorPickerTriggered(widget: wref<inkWidget>) -> Bool {
    let result = wrappedMethod(widget);
    CCUIF56Probe.Get().Note(s"menu: open \(inkWidgetRef.IsVisible(this.m_colorPicker))");
    return result;
}

@wrapMethod(characterCreationBodyMorphMenu)
public final func HideColorPicker(index: Int32) -> Void {
    CCUIF56Probe.Get().Note(s"menu: hide, was open \(inkWidgetRef.IsVisible(this.m_colorPicker))");
    wrappedMethod(index);
}

public class CCUIF56Probe extends ScriptableService {
    private let m_notes: String;
    private let m_at: Vector2;
    private let m_moves: Int32;
    private let m_seen: wref<characterCreationBodyMorphMenu>;
    private let m_sample: String;

    public static func Get() -> ref<CCUIF56Probe> {
        return GameInstance.GetScriptableServiceContainer().GetService(n"CCUIF56Probe") as CCUIF56Probe;
    }

    public func Note(text: String) {
        this.m_notes += text + " | ";
    }

    // What happened since the last call.
    public func Notes() -> String {
        let all = "notes " + this.m_notes;
        this.m_notes = "";
        return all;
    }

    private func Listen(menu: wref<characterCreationBodyMorphMenu>) {
        if this.m_seen != menu {
            this.m_seen = menu;
            menu.RegisterToGlobalInputCallback(n"OnPostOnRelative", this, n"OnPointer");
            menu.RegisterToGlobalInputCallback(n"OnPostOnRelease", this, n"OnReleased");
        }
    }

    // Where the game has the pointer, and how many moves it has heard of. The game moves its pointer by itself too
    // (closing the color picker does), so this is not where the driver sent it.
    public func At() -> String = s"\(this.m_moves) \(this.m_at.X) \(this.m_at.Y)"

    protected cb func OnPointer(e: ref<inkPointerEvent>) -> Bool {
        this.m_at = e.GetScreenSpacePosition();
        this.m_moves += 1;
        return false;
    }

    protected cb func OnReleased(e: ref<inkPointerEvent>) -> Bool {
        if e.IsAction(n"click") {
            let at = e.GetScreenSpacePosition();
            let target = e.GetTarget();
            let name = IsDefined(target) ? NameToString(target.GetName()) : "nothing";
            this.Note(s"released on \(name) at \(at.X) \(at.Y) handled \(e.IsHandled()) lastkey \(CCUIPadInput.LastPressIsKey())");
        }
        return false;
    }

    public func Guard(on: Bool, index: Int32) -> Bool = this.Menu().CCUIF56_Guard(on, index)

    // What a click on the bar does for the list (all of it, or one part), `count` times.
    public func Part(what: String, count: Int32) {
        let search = this.Menu().m_ccuiSearch;
        if StrLen(this.m_sample) == 0 {
            for row in search.m_rows {
                this.m_sample += CCUI_SearchText(row) + "\n";
            }
        }
        let i = 0;
        while i < count {
            switch what {
                case "lower": UTF8StrLower(this.m_sample); break;
                case "fold": search.Fold(this.m_sample); break;
                case "read": this.ReadTexts(search); break;
                case "filter": search.Filter(); break;
                case "clicks": search.ReadRows(); search.Filter(); break;
                case "fresh": search.m_all = ""; search.ReadRows(); search.Filter(); break;
            }
            i += 1;
        }
    }

    private func ReadTexts(search: ref<CCUIOptionSearch>) {
        for row in search.m_rows {
            CCUI_SearchText(row);
        }
    }

    public func Set(text: String) {
        this.Menu().m_ccuiSearch.m_bar.SetText(text);
    }

    public func Text() -> String = this.Menu().m_ccuiSearch.m_bar.GetText()

    private let m_area: wref<inkCompoundWidget>;
    private let m_root: ref<inkWidget>;

    private func Menu() -> wref<characterCreationBodyMorphMenu> {
        let pad = CCUIPadInput.Get();
        if !IsDefined(pad) {
            return null;
        }
        return pad.Menu();
    }

    public func Ready() -> Bool {
        let menu = this.Menu();
        if !IsDefined(menu) || !IsDefined(menu.m_ccuiSearch) || !IsDefined(menu.m_ccuiOverlay) {
            return false;
        }
        this.Listen(menu);
        return true;
    }

    public func State() -> String {
        return this.Menu().CCUIF56_State();
    }

    public func Rows() -> String {
        return this.Menu().CCUIF56_Rows();
    }

    public func Where(what: String, index: Int32) -> String {
        return this.Menu().CCUIF56_Where(what, index);
    }

    // What each row is found by, a line each, in the list's order (nothing may be filtered).
    public func Names() -> String {
        let search = this.Menu().m_ccuiSearch;
        search.ReadRows();
        let all = "";
        for name in search.m_names {
            all += name + "\n";
        }
        return all;
    }

    // The game writes its log in blocks: 300 lines push out whatever came before.
    public func Fill() {
        let i = 0;
        while i < 300 {
            ModLog(n"ccui_f56_probe", "filler, so that the lines before this one reach the file");
            i += 1;
        }
    }

    // The driver's way out when its End and Backspace leave text in the bar.
    public func Empty() {
        this.Menu().m_ccuiSearch.m_bar.SetText("");
    }

    // Without the bar / with it. The list keeps its place.
    public func Bar(on: Bool) {
        if on {
            this.m_root.Reparent(this.m_area);
            return;
        }
        this.m_root = this.Menu().m_ccuiSearch.m_bar.GetRootWidget();
        this.m_area = this.m_root.GetParentWidget() as inkCompoundWidget;
        this.m_area.RemoveChild(this.m_root);
    }

    // `count` times what one typed key costs in script: the text changes, and most rows go or
    // come back.
    public func Keys(count: Int32) {
        let bar = this.Menu().m_ccuiSearch.m_bar;
        let i = 0;
        while i < count {
            bar.SetText(i % 2 == 0 ? "HAIR" : "");
            i += 1;
        }
        bar.SetText("");
    }

    // `count` calls of the timer that Codeware runs for the grid's box (not the bar's).
    public func Ticks(count: Int32) {
        let box = this.Menu().m_ccuiOverlay.m_searchInput;
        let i = 0;
        while i < count {
            box.OnHoldTick(null);
            i += 1;
        }
    }
}
