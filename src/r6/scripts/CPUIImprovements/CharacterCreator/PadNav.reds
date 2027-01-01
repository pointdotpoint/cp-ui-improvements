// Controller support for the grids.
//   On the option list: A on a highlighted row that has a grid (◁ ▦ ▷) opens its grid, with
//     the pad's focus on the applied entry. A on the row's ◁ / ▷ still steps it as before.
//   In the grid: D-pad moves the focus, A applies, LB / RB page, Y favorites, B closes. See
//     OptionGridOverlay's controller section.
// The controller's buttons are read raw (Codeware's Input/Key), so keyboard and mouse work as
// before and presses from a controller are told apart from mouse clicks. B needs nothing here:
// it's the menu's "back", which already closes the grid (MenuHooks.reds OnButtonRelease).
module CPUIImprovements.CharacterCreator

public func CCUI_PadSelect() -> Int32 = 1
public func CCUI_PadUp() -> Int32 = 3
public func CCUI_PadDown() -> Int32 = 4
public func CCUI_PadLeft() -> Int32 = 5
public func CCUI_PadRight() -> Int32 = 6
public func CCUI_PadPrior() -> Int32 = 7
public func CCUI_PadNext() -> Int32 = 8
public func CCUI_PadMark() -> Int32 = 9

public func CCUI_PadButtonOf(key: EInputKey) -> Int32 {
    switch EnumValueToString("EInputKey", Cast<Int64>(EnumInt(key))) {
        case "IK_Pad_A_CROSS":
            return CCUI_PadSelect();
        case "IK_Pad_DigitUp":
            return CCUI_PadUp();
        case "IK_Pad_DigitDown":
            return CCUI_PadDown();
        case "IK_Pad_DigitLeft":
            return CCUI_PadLeft();
        case "IK_Pad_DigitRight":
            return CCUI_PadRight();
        case "IK_Pad_LeftShoulder":
            return CCUI_PadPrior();
        case "IK_Pad_RightShoulder":
            return CCUI_PadNext();
        case "IK_Pad_Y_TRIANGLE":
            return CCUI_PadMark();
    }
    return 0;
}

// Receives every key from Codeware's Input/Key callback and passes the controller's buttons
// (and mouse presses) to the appearance menu that's open. Registered the first time a menu
// builds its list, not from OnLoad (too early for game systems).
public class CCUIPadInput extends ScriptableService {
    private let m_menu: wref<characterCreationBodyMorphMenu>;
    private let m_registered: Bool;
    private let m_padSeen: Bool;
    private let m_lastPress: EInputKey;

    public static func Get() -> ref<CCUIPadInput> {
        return GameInstance.GetScriptableServiceContainer()
            .GetService(n"CPUIImprovements.CharacterCreator.CCUIPadInput") as CCUIPadInput;
    }

    // The appearance menu that last built its list (null once it's gone).
    public func Menu() -> wref<characterCreationBodyMorphMenu> {
        return this.m_menu;
    }

    public func Attach(menu: ref<characterCreationBodyMorphMenu>) {
        this.m_menu = menu;
        if !this.m_registered {
            GameInstance.GetCallbackSystem().RegisterCallback(n"Input/Key", this, n"OnKeyInput");
            this.m_registered = true;
        }
    }

    // The last press was a key of the keyboard, not a mouse or controller button. Some keys (F,
    // Enter) reach the menu as clicks, which look the same as the mouse's.
    public static func LastPressIsKey() -> Bool {
        let self = CCUIPadInput.Get();
        if !IsDefined(self) || Equals(self.m_lastPress, EInputKey.IK_None) {
            return false;
        }
        let name = EnumValueToString("EInputKey", Cast<Int64>(EnumInt(self.m_lastPress)));
        return !StrBeginsWith(name, "IK_Pad") && StrFindFirst(name, "Mouse") < 0;
    }

    private cb func OnKeyInput(event: ref<KeyInputEvent>) {
        if !IsDefined(this.m_menu) {
            return;
        }
        let key = event.GetKey();
        let action = event.GetAction();
        if Equals(action, EInputAction.IACT_Press) {
            this.m_lastPress = key;
        }
        // A mouse press ends the pad's focus before its release clicks anything.
        if Equals(action, EInputAction.IACT_Press) && Equals(key, EInputKey.IK_LeftMouse) {
            this.m_menu.CCUI_PadMouse();
            return;
        }
        if !Equals(action, EInputAction.IACT_Release) {
            return;
        }
        let button = CCUI_PadButtonOf(key);
        if button != 0 {
            if !this.m_padSeen {
                this.m_padSeen = true;
                CCUI_Log(s"pad: controller buttons reach the mod (\(EnumValueToString("EInputKey", Cast<Int64>(EnumInt(key)))))");
            }
            this.m_menu.CCUI_PadButton(button);
        }
    }
}

// ---- the menu ----

// The grid row the pointer (or the pad's highlight) is on; set from the row's OnEnter / OnLeave
// (SelectorGallery.reds).
@addField(characterCreationBodyMorphMenu)
private let m_ccuiHoveredRow: wref<characterCreationBodyMorphOption>;

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_SetHoveredRow(row: wref<characterCreationBodyMorphOption>, hovered: Bool) {
    if hovered {
        this.m_ccuiHoveredRow = row;
    } else if this.m_ccuiHoveredRow == row {
        this.m_ccuiHoveredRow = null;
    }
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_PadMouse() {
    if IsDefined(this.m_ccuiSearch) {
        this.m_ccuiSearch.Focus().MouseDown(true);
    }
    if IsDefined(this.m_ccuiOverlay) {
        this.m_ccuiOverlay.PadStop();
        this.m_ccuiOverlay.SearchFocus().MouseDown(false);
    }
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_PadButton(button: Int32) {
    CCUI_Log(s"pad: button \(button), grid open \(this.CCUI_IsOpen())");
    if this.CCUI_IsOpen() {
        this.m_ccuiOverlay.PadHandle(button);
        return;
    }
    // On the list: A on a grid row opens its grid, unless the color picker or the leave
    // confirmation is up.
    if button != CCUI_PadSelect() || !IsDefined(this.m_ccuiHoveredRow)
        || inkWidgetRef.IsVisible(this.m_colorPicker) || inkWidgetRef.IsVisible(this.m_backConfirmation) {
        return;
    }
    let option = this.m_ccuiHoveredRow.CCUI_PadGridOption();
    if IsDefined(option) {
        this.PlaySound(n"Button", n"OnPress");
        this.CCUI_OpenFor(option, this.m_ccuiHoveredRow);
        this.m_ccuiOverlay.PadStart();
    }
}
