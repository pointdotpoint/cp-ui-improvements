// Hooks into the character creator appearance menu (also used by mirrors and ripperdocs).
// Rows listed in GridTargets.reds get a vanilla-style grid button that opens OptionGridOverlay.
module CPUIImprovements.CharacterCreator
import Codeware.UI.*

// Every grid-enabled option currently in the list, refreshed as the system updates them.
@addField(characterCreationBodyMorphMenu)
private let m_ccuiOptions: array<wref<CharacterCustomizationOption>>;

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

@addField(characterCreationBodyMorphMenu)
private let m_ccuiOverlay: ref<OptionGridOverlay>;

@wrapMethod(characterCreationBodyMorphMenu)
public final func InitializeList() -> Void {
    ArrayClear(this.m_ccuiOptions);
    ArrayClear(this.m_ccuiRows);
    this.m_ccuiHoveredRow = null;
    // HUD Painter's colors, before any of the mod's widgets are drawn (HudColors.reds).
    let colors = CCUIHudColors.Get();
    if IsDefined(colors) {
        colors.Refresh();
    }
    wrappedMethod();
    CCUI_Log(s"InitializeList done, \(ArraySize(this.m_ccuiOptions)) grid rows");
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
    if CCUI_IsGridSlot(option.info.uiSlot) && CCUI_EntryCount(option.info) > 1 {
        let row = widget.GetController() as characterCreationBodyMorphOption;
        if IsDefined(row) {
            ArrayPush(this.m_ccuiOptions, option);
            row.CCUI_EnableGallery(this);
            CCUI_Log(s"grid row \(NameToString(option.info.uiSlot)): \(CCUI_EntryCount(option.info)) entries, current=\(option.currIndex)");
        }
    }
    // Every row can be minimized; keyed by the option's internal name (unique, unlike uiSlot).
    this.CCUI_AttachCollapse(widget, option.info.name);
    return widget;
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnOptionUpdated(evt: ref<gameuiCharacterCustomizationSystem_OnOptionUpdatedEvent>) -> Bool {
    let result = wrappedMethod(evt);
    if IsDefined(evt.option) && CCUI_IsGridSlot(evt.option.info.uiSlot) {
        let slot = evt.option.info.uiSlot;
        let i = 0;
        while i < ArraySize(this.m_ccuiOptions) {
            if IsDefined(this.m_ccuiOptions[i]) && Equals(this.m_ccuiOptions[i].info.uiSlot, slot) {
                this.m_ccuiOptions[i] = evt.option;
            }
            i += 1;
        }
        if IsDefined(this.m_ccuiActive) && Equals(this.m_ccuiActive.info.uiSlot, slot) {
            this.m_ccuiActive = evt.option;
            if IsDefined(this.m_ccuiOverlay) {
                this.m_ccuiOverlay.Refresh(evt.option);
            }
        }
    }
    return result;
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
    if this.m_ccuiOverlay.IsOpenFor(option.info.uiSlot) {
        return;
    }
    // Prefer the freshest copy tracked for this slot.
    for tracked in this.m_ccuiOptions {
        if IsDefined(tracked) && Equals(tracked.info.uiSlot, option.info.uiSlot) {
            option = tracked;
        }
    }
    this.m_ccuiActive = option;
    this.m_ccuiActiveRow = row;
    this.m_ccuiOverlay.Open(option);
    this.m_scrollController.SetInputDisabled(true);
    this.m_ccuiCameraSlot = this.GetSlotName(option);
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

// While a grid is open the camera stays on its row's view. A pick can make the game update
// other rows (a hairstyle brings its own color rows), and vanilla moves the camera to each
// updated row's view when it isn't busy, so the camera would swing away and come back on the
// next pick. Called after every vanilla handler that can move it with a grid open.
@addMethod(characterCreationBodyMorphMenu)
private func CCUI_HoldCamera() {
    if CCUI_HoldsCamera(this.CCUI_IsOpen(), this.m_ccuiCameraSlot) {
        this.RequestCameraChange(this.m_ccuiCameraSlot);
    }
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnSliderChange(widget: wref<inkWidget>) -> Bool {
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
    this.CCUI_HoldCamera();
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
    CCUI_Log(s"apply \(NameToString(option.info.uiSlot)) #\(index) (current=\(current), row=\(this.CCUI_ActiveRowIndex()), busy=\(EnumInt(this.m_busySwitchingAppearance)), finalized=\(this.m_updatingFinalizedState))");
    if index == current || !CCUI_CanSelect(index, count) {
        return;
    }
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
    // Move the grid's highlight and footer star now, without waiting for OnOptionUpdated. If it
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
