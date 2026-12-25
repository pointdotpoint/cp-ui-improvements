// Hooks into the character creator appearance menu (also used by mirrors and ripperdocs).
// Every 'Selector' row with a choice (GridTargets.reds) gets a vanilla-style grid button that
// opens OptionGridOverlay.
module CPUIImprovements.CharacterCreator
import Codeware.UI.*

// The rows of the list that have, or had, a grid, and the key each one holds (CCUI_RowKey), same
// order. A row that drops to one entry loses its grid but keeps its key: it may get entries again.
@addField(characterCreationBodyMorphMenu)
private let m_ccuiGridRows: array<wref<characterCreationBodyMorphOption>>;

@addField(characterCreationBodyMorphMenu)
private let m_ccuiKeys: array<CName>;

// The option whose grid is open.
@addField(characterCreationBodyMorphMenu)
private let m_ccuiActive: wref<CharacterCustomizationOption>;

// That option's row. The row is what ◁ ▷ step and what the list shows, so the grid applies
// through it and reads the current entry from it (bug #1148379).
@addField(characterCreationBodyMorphMenu)
private let m_ccuiActiveRow: wref<characterCreationBodyMorphOption>;

// The camera view of the open grid's row (UI_Hairs for hairstyle, ...), held while it's open.
@addField(characterCreationBodyMorphMenu)
private let m_ccuiCameraSlot: CName;

// The view the creator's preview last reported (its OnSetCameraSetupEvent), and how many
// times the grid has put the camera back since it opened or since the last pick.
@addField(characterCreationBodyMorphMenu)
private let m_ccuiCameraNow: CName;

@addField(characterCreationBodyMorphMenu)
private let m_ccuiCameraFixes: Int32;

@addField(characterCreationBodyMorphMenu)
private let m_ccuiOverlay: ref<OptionGridOverlay>;

@wrapMethod(characterCreationBodyMorphMenu)
public final func InitializeList() -> Void {
    ArrayClear(this.m_ccuiGridRows);
    ArrayClear(this.m_ccuiKeys);
    ArrayClear(this.m_ccuiRows);
    this.m_ccuiHoveredRow = null;
    // HUD Painter's colors, before any of the mod's widgets are drawn (HudColors.reds).
    let colors = CCUIHudColors.Get();
    if IsDefined(colors) {
        colors.Refresh();
    }
    wrappedMethod();
    CCUI_Log(s"InitializeList done, \(ArraySize(this.m_ccuiGridRows)) grid rows");
    this.CCUI_EnsureUI();
    let pad = CCUIPadInput.Get();
    if IsDefined(pad) {
        pad.Attach(this);
    }
    // The list was rebuilt; a grid left open would point at a stale option.
    this.CCUI_Close();
}

@wrapMethod(characterCreationBodyMorphMenu)
public final func CreateEntry(const option: ref<CharacterCustomizationOption>) -> wref<inkWidget> {
    let widget = wrappedMethod(option);
    let row = widget.GetController() as characterCreationBodyMorphOption;
    let grid = "no:a color row";
    if IsDefined(row) {
        row.CCUI_Track(this);
        grid = this.CCUI_UpdateRow(row);
    }
    CCUI_Log(s"row \(CCUI_Describe(option)) grid=\(grid)");
    // Every row can be minimized; keyed by the option's internal name (unique, unlike uiSlot).
    this.CCUI_AttachCollapse(widget, option.info.name);
    return widget;
}

// Gives a row its grid or takes it away, by the entries it has now. Returns what it did, for the
// debug log.
@addMethod(characterCreationBodyMorphMenu)
private func CCUI_UpdateRow(row: ref<characterCreationBodyMorphOption>) -> String {
    let option = row.GetSelectorOption();
    let place = -1;
    let i = 0;
    while i < ArraySize(this.m_ccuiGridRows) {
        if this.m_ccuiGridRows[i] == row {
            place = i;
        }
        i += 1;
    }
    if !IsDefined(option) || !CCUI_GetsGrid(CCUI_UsesColorPicker(option.info), row.CCUI_EntriesNow()) {
        row.CCUI_SetGallery(false);
        return "no:nothing to choose";
    }
    let key = CCUI_RowKeyOf(option.info);
    if !IsNameValid(key) || !CCUI_KeyIsFree(this.m_ccuiKeys, key, place) {
        row.CCUI_SetGallery(false);
        return "no:its key is taken by another row";
    }
    if place >= 0 {
        this.m_ccuiKeys[place] = key;
    } else {
        ArrayPush(this.m_ccuiGridRows, row);
        ArrayPush(this.m_ccuiKeys, key);
    }
    row.CCUI_SetGallery(true);
    return "yes";
}

// From a row each time the game put another option in it, or none (SelectorGallery.reds). Vanilla
// builds the list once and then swaps options in place, and the entries can change with them: Lip
// Makeup has one until a lip style is picked, Beard Style drops to one with some beards.
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_OnRowOption(row: ref<characterCreationBodyMorphOption>) {
    let had = row.CCUI_HasGrid();
    let grid = this.CCUI_UpdateRow(row);
    if NotEquals(had, row.CCUI_HasGrid()) {
        CCUI_Log(s"changed \(CCUI_Describe(row.GetSelectorOption())) grid=\(grid)");
    }
    if !IsDefined(this.m_ccuiActive) || !(this.m_ccuiActiveRow == row) {
        return;
    }
    if !row.CCUI_HasGrid() {
        this.CCUI_Close();
        return;
    }
    this.m_ccuiActive = row.GetSelectorOption();
    if IsDefined(this.m_ccuiOverlay) {
        this.m_ccuiOverlay.Refresh(this.m_ccuiActive);
    }
}

// For the debug log.
public func CCUI_Describe(option: wref<CharacterCustomizationOption>) -> String {
    if !IsDefined(option) || !IsDefined(option.info) {
        return "none";
    }
    return s"\(NameToString(option.info.name)) key=\(NameToString(CCUI_RowKeyOf(option.info))) slot=\(NameToString(option.info.uiSlot)) kind=\(CCUI_KindName(option.info)) entries=\(CCUI_EntryCount(option.info)) current=\(option.currIndex)";
}

// While a grid is open, "back" closes it and confirm/randomize are swallowed
// so a click can't finish character creation or reroll the preset. While its search box has
// focus, keys only type (Esc leaves the box, see OptionGridOverlay.SwallowWhileTyping).
@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
    if this.CCUI_IsOpen() && !evt.IsHandled() {
        if this.m_ccuiOverlay.SwallowWhileTyping(evt) {
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"back") {
            CCUI_Log("back: closed the grid");
            this.CCUI_Close();
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"one_click_confirm") || evt.IsAction(n"character_preview_randomize") {
            evt.Handle();
            return true;
        }
    }
    return wrappedMethod(evt);
}

// Close the grid before the game finalizes the character.
@wrapMethod(characterCreationBodyMorphMenu)
public final func ConfirmCustomizedCharacter() -> Void {
    CCUI_Log(s"confirm (finalized=\(this.m_updatingFinalizedState), busy=\(EnumInt(this.m_busySwitchingAppearance)), gridOpen=\(this.CCUI_IsOpen()))");
    this.CCUI_Close();
    wrappedMethod();
}

@addMethod(characterCreationBodyMorphMenu)
private func CCUI_EnsureUI() {
    if IsDefined(this.m_ccuiOverlay) {
        return;
    }
    // Added to the menu root last so it draws above the option list.
    this.m_ccuiOverlay = OptionGridOverlay.Create(this);
    this.m_ccuiOverlay.Reparent(this.GetRootCompoundWidget(), this);
    CCUI_Info(s"Character Creator UI Improvements \(CCUI_Version()) ready");
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_IsOpen() -> Bool {
    return IsDefined(this.m_ccuiOverlay) && this.m_ccuiOverlay.IsOpen();
}

// Called by a row's grid button (or the pad's A on the row) with that row and its option.
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_OpenFor(option: wref<CharacterCustomizationOption>, row: wref<characterCreationBodyMorphOption>) {
    if !IsDefined(option) || !IsDefined(this.m_ccuiOverlay) {
        CCUI_Log("open requested without an option");
        return;
    }
    // Already open for this row (the pad's A and the ▦ click can both arrive).
    let key = CCUI_RowKeyOf(option.info);
    if this.m_ccuiOverlay.IsOpenFor(key) {
        return;
    }
    this.m_ccuiActive = option;
    this.m_ccuiActiveRow = row;
    this.m_ccuiOverlay.Open(option);
    this.m_scrollController.SetInputDisabled(true);
    this.m_ccuiCameraSlot = this.GetSlotName(option);
    this.m_ccuiCameraFixes = 0;
    this.m_ccuiCameraHoldQueued = false;
    CCUI_Log(s"camera: grid \(NameToString(option.info.uiSlot)) holds \(NameToString(this.m_ccuiCameraSlot)) (camera at \(NameToString(this.m_ccuiCameraNow)))");
    this.RequestCameraChange(this.m_ccuiCameraSlot);
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_Close() {
    if IsDefined(this.m_ccuiOverlay) && this.m_ccuiOverlay.IsOpen() {
        this.m_ccuiOverlay.Close();
        this.m_scrollController.SetInputDisabled(false);
    }
    this.m_ccuiActive = null;
    this.m_ccuiActiveRow = null;
    this.m_ccuiCameraSlot = n"None";
}

// While a grid is open the camera stays on its row's view. Three layers, because the 1.1.1
// test build that only had the first still zoomed out and in on some hairstyle picks:
// 1. After every vanilla handler that can move the camera, ask for the grid's view again.
// 2. Vanilla's own move to another row's view is skipped at the source (OnSliderChange below),
//    and rows under the grid don't move it on hover (OnHoverOverOption below).
// 3. Whatever else moves it (the game itself, a delayed request, another mod), the creator's
//    preview reports the new view (OnSetCameraSetupEvent) and the grid puts it back on the
//    next frame, a few times at most per pick so it can't fight something forever.
@addMethod(characterCreationBodyMorphMenu)
private func CCUI_HoldCamera() {
    if CCUI_HoldsCamera(this.CCUI_IsOpen(), this.m_ccuiCameraSlot) {
        this.RequestCameraChange(this.m_ccuiCameraSlot);
    }
}

// Vanilla moves the camera to the changed row's view when the menu isn't busy, and also runs
// this when the game updates a row after a pick. With a grid open and another row's view, the
// menu is marked busy first, as vanilla itself would mark it: vanilla then skips only its camera
// move and still applies the change, and the busy state ends as it would have.
@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnSliderChange(widget: wref<inkWidget>) -> Bool {
    if this.CCUI_IsOpen() {
        let row = widget.GetController() as characterCreationBodyMorphOption;
        if IsDefined(row) && IsDefined(row.GetSelectorOption()) {
            let slot = this.GetSlotName(row.GetSelectorOption());
            let available = Equals(this.m_busySwitchingAppearance, BusySwitchingReason.AVAILABLE);
            CCUI_Log(s"camera: row \(NameToString(row.GetSelectorOption().info.uiSlot)) changed, its view \(NameToString(slot)), busy=\(EnumInt(this.m_busySwitchingAppearance)), grid holds \(NameToString(this.m_ccuiCameraSlot))");
            if available && CCUI_IsStrayCamera(true, this.m_ccuiCameraSlot, slot) {
                CCUI_Log(s"camera: skipped vanilla's move to \(NameToString(slot))");
                this.m_busySwitchingAppearance = BusySwitchingReason.SWAPPING;
            }
        }
    }
    let result = wrappedMethod(widget);
    this.CCUI_HoldCamera();
    return result;
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnColorChange(widget: wref<inkWidget>) -> Bool {
    let result = wrappedMethod(widget);
    this.CCUI_HoldCamera();
    return result;
}

// After a preset the game sends the camera to the default view.
@wrapMethod(characterCreationBodyMorphMenu)
public final func RefreshList() -> Void {
    wrappedMethod();
    if this.CCUI_IsOpen() {
        CCUI_Log(s"camera: list refreshed with the grid open (default view \(NameToString(this.m_defaultPreviewSlot)))");
    }
    this.CCUI_HoldCamera();
}

// The rows are under the grid while it's open; vanilla's hover move is a delayed request, which
// would land after any hold, so it isn't made at all.
@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnHoverOverOption(e: ref<inkPointerEvent>) -> Bool {
    if this.CCUI_IsOpen() {
        CCUI_Log("camera: ignored a row hover under the grid");
        return false;
    }
    return wrappedMethod(e);
}

// The creator's preview (also at mirrors and ripperdocs) hears of every camera view change
// here, whatever asked for it; vanilla poses V for the view. The menu showing the grid is the
// one the pad service is attached to (PadNav.reds).
@wrapMethod(inkCharacterCreationPuppetPreviewGameController)
protected cb func OnSetCameraSetupEvent(index: Uint32, slotName: CName) -> Bool {
    let result = wrappedMethod(index, slotName);
    CCUI_Log(s"camera: preview set to \(NameToString(slotName)) (#\(index))");
    let pad = CCUIPadInput.Get();
    if IsDefined(pad) {
        let menu = pad.Menu();
        if IsDefined(menu) {
            menu.CCUI_CameraReported(slotName);
        }
    }
    return result;
}

// From the creator's preview each time the camera goes to a view.
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_CameraReported(slot: CName) {
    this.m_ccuiCameraNow = slot;
    if !CCUI_HoldsCamera(this.CCUI_IsOpen(), this.m_ccuiCameraSlot) {
        return;
    }
    CCUI_Log(s"camera: preview went to \(NameToString(slot)), grid holds \(NameToString(this.m_ccuiCameraSlot)), busy=\(EnumInt(this.m_busySwitchingAppearance))");
    // Not from inside the preview's own camera change: on the next frame, once.
    if CCUI_IsStrayCamera(true, this.m_ccuiCameraSlot, slot) && !this.m_ccuiCameraHoldQueued {
        this.m_ccuiCameraHoldQueued = true;
        this.QueueEvent(new CCUICameraHoldEvent());
    }
}

// Queued by CCUI_CameraReported when the camera left the open grid's view.
public class CCUICameraHoldEvent extends Event {}

@addField(characterCreationBodyMorphMenu)
private let m_ccuiCameraHoldQueued: Bool;

// Puts the camera back if it's still away (a hold may have done it already); counts only
// the put-backs it makes.
@addMethod(characterCreationBodyMorphMenu)
protected cb func OnCCUICameraHold(evt: ref<CCUICameraHoldEvent>) -> Bool {
    this.m_ccuiCameraHoldQueued = false;
    if CCUI_CorrectsCamera(this.CCUI_IsOpen(), this.m_ccuiCameraSlot, this.m_ccuiCameraNow, this.m_ccuiCameraFixes) {
        this.m_ccuiCameraFixes += 1;
        CCUI_Log(s"camera: put back on \(NameToString(this.m_ccuiCameraSlot)) from \(NameToString(this.m_ccuiCameraNow)) (\(this.m_ccuiCameraFixes)/\(CCUI_MaxCameraFixes()))");
        this.RequestCameraChange(this.m_ccuiCameraSlot);
    } else if CCUI_IsStrayCamera(this.CCUI_IsOpen(), this.m_ccuiCameraSlot, this.m_ccuiCameraNow) {
        CCUI_Log(s"camera: left on \(NameToString(this.m_ccuiCameraNow)) after \(this.m_ccuiCameraFixes) put-backs since the last pick");
    }
    return true;
}

// The entry the open grid's row shows, or -1 without a usable row.
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_ActiveRowIndex() -> Int32 {
    return IsDefined(this.m_ccuiActiveRow) ? this.m_ccuiActiveRow.CCUI_SelectedIndex() : -1;
}

// Applies a grid pick the way ◁ ▷ apply a step: the row takes the entry (label and the index the
// arrows step from), and its OnSliderChange callback makes the game apply it, with vanilla's
// camera, busy and telemetry handling. Up to 1.1.0 only the game was told, and the row waited
// for the game to report the change back, which doesn't reach it on every setup (#1148379).
@addMethod(characterCreationBodyMorphMenu)
public func CCUI_Apply(index: Int32) {
    let option = this.m_ccuiActive;
    if !IsDefined(option) {
        return;
    }
    let count = CCUI_EntryCount(option.info);
    let current = CCUI_CurrentIndex(this.CCUI_ActiveRowIndex(), Cast<Int32>(option.currIndex), count);
    CCUI_Log(s"apply \(NameToString(CCUI_RowKeyOf(option.info))) #\(index) (current=\(current), row=\(this.CCUI_ActiveRowIndex()), busy=\(EnumInt(this.m_busySwitchingAppearance)), finalized=\(this.m_updatingFinalizedState))");
    if index == current || !CCUI_CanSelect(index, count) {
        return;
    }
    // A new pick: the camera hold may put the camera back again.
    this.m_ccuiCameraFixes = 0;
    if !IsDefined(this.m_ccuiActiveRow) || !this.m_ccuiActiveRow.CCUI_Select(index) {
        // No row to go through: tell the game directly, as OnSliderChange would.
        CCUI_Log("apply without a row");
        if Equals(this.m_busySwitchingAppearance, BusySwitchingReason.AVAILABLE) {
            this.RequestCameraChange(this.GetSlotName(option));
            this.m_busySwitchingAppearance = BusySwitchingReason.SWAPPING;
        }
        this.GetCharacterCustomizationSystem().ApplyChangeToOption(option, Cast<Uint32>(index));
        this.GetTelemetrySystem().LogInitialChoiceOptionSelected(option, Cast<Uint32>(index));
    }
    this.PlaySound(n"Button", n"OnPress");
    // Move the grid's highlight and footer star now, without waiting for the row's new option. If it
    // already came (with a new option object), m_ccuiActive is that one, not the local above.
    if IsDefined(this.m_ccuiOverlay) && IsDefined(this.m_ccuiActive) {
        this.m_ccuiOverlay.Refresh(this.m_ccuiActive);
    }
}

// Queued by the grid's search box when it loses focus without the player leaving it.
public class CCUISearchRefocusEvent extends Event {}

@addMethod(characterCreationBodyMorphMenu)
protected cb func OnCCUISearchRefocus(evt: ref<CCUISearchRefocusEvent>) -> Bool {
    if IsDefined(this.m_ccuiOverlay) {
        this.m_ccuiOverlay.RestoreSearchFocus();
    }
    return true;
}
