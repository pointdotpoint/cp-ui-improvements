// A typed key that also arrives as a click (F, Enter) is held back before any widget hears of it
// (SearchFocus.reds: OnEarlyRelease). Whether the game then skips the button under the pointer
// isn't documented, and most of its buttons here don't look whether an event was already
// handled. So they're told: the key only types, it doesn't press what the pointer rests on.
module CPUIImprovements.CharacterCreator

// True only for a key somebody already handled; never for the mouse's or controller's clicks,
// and never for F or Enter while no search box is in use.
public func CCUI_IsHeldBack(e: ref<inkPointerEvent>) -> Bool {
    return e.IsHandled() && CCUIPadInput.LastPressIsKey();
}

// The same for what a button does while a key is down or repeats: nothing marks those events, so
// this asks whether the player is in a search box.
public func CCUI_IsTypingKey() -> Bool {
    let pad = CCUIPadInput.Get();
    if !IsDefined(pad) || !CCUIPadInput.LastPressIsKey() {
        return false;
    }
    let menu = pad.Menu();
    return IsDefined(menu) && menu.CCUI_IsTyping();
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_IsTyping() -> Bool {
    return IsDefined(this.m_ccuiSearch) && this.m_ccuiSearch.Focus().IsTyping()
        || IsDefined(this.m_ccuiOverlay) && this.m_ccuiOverlay.SearchFocus().IsTyping();
}

// ---- the rows ----

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnNext(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnPrev(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphColorOption)
protected cb func OnNext(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphColorOption)
protected cb func OnPrev(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphOptionColorPickerButton)
protected cb func OnTrigger(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationVoiceOverSwitcher)
protected cb func OnSwitch(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

// ---- the menu's buttons (RANDOMIZE: OptionSearch.reds) ----

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnPreset1(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnPreset2(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnPreset3(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnOpenRandomizationSettings(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnPrevious(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

// NEXT: the menu itself hears of the click and would finish the page.
@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnRelease(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnRandomizePress(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsTypingKey() {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnColorPickerClose(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnConfirmationConfirm(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(characterCreationBodyMorphMenu)
protected cb func OnConfirmationClose(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

// ---- the color picker and the randomizer's settings ----

@wrapMethod(characterCreationBodyMorphOptionColorPickerItem)
protected cb func OnSelect(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(e) {
        return false;
    }
    return wrappedMethod(e);
}

@wrapMethod(gameuiCharacterRandomizationController)
protected cb func OnLockSwitched(evt: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsHeldBack(evt) {
        return false;
    }
    return wrappedMethod(evt);
}

// A or D held down steps the randomizer's slider.
@wrapMethod(PunkScoreSelectorControllerInt)
protected cb func OnShortcutRepeat(e: ref<inkPointerEvent>) -> Bool {
    if CCUI_IsTypingKey() {
        return false;
    }
    return wrappedMethod(e);
}
