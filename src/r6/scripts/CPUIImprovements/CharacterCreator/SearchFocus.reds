// Keyboard focus of a search box, shared by the bar above the options list (OptionSearch.reds) and
// the box in the grids (OptionGridOverlay.reds). While the player is in the box, keys only type:
// the menu's own (R randomize, F confirm, A / D step a row, Q / E turn V, Esc) are held off.
module CPUIImprovements.CharacterCreator
import Codeware.UI.*

public class CCUISearchFocus extends IScriptable {
    private let m_menu: wref<characterCreationBodyMorphMenu>;
    private let m_input: wref<TextInput>;
    // The box can only be in use while this is visible (the grid; the bar itself).
    private let m_host: wref<inkWidget>;
    // The player is in the box: the menu's keys are held off.
    private let m_typing: Bool;
    // The player put the focus in the box and hasn't left it (Esc, Enter, a click elsewhere, the
    // box going away). If the box loses focus while this is set, something else took it (another
    // mod clearing the menu's focus) and the box takes it back.
    private let m_keep: Bool;
    private let m_listening: Bool;
    // V's preview has its Q / E off because of this box.
    private let m_previewHeld: Bool;

    public static func Create(menu: wref<characterCreationBodyMorphMenu>, input: ref<TextInput>, host: wref<inkWidget>) -> ref<CCUISearchFocus> {
        let self = new CCUISearchFocus();
        self.m_menu = menu;
        self.m_input = input;
        self.m_host = host;
        let root = input.GetRootWidget();
        root.RegisterToCallback(n"OnInputKey", self, n"OnKey");
        root.RegisterToCallback(n"OnFocusLost", self, n"OnFocusLost");
        return self;
    }

    public func IsTyping() -> Bool = this.m_typing

    public func IsFocused() -> Bool {
        return IsDefined(this.m_input) && this.m_input.IsFocused();
    }

    private func IsOpen() -> Bool {
        return IsDefined(this.m_host) && this.m_host.IsVisible();
    }

    // The player clicked the box.
    public func Enter() {
        if !IsDefined(this.m_menu) || !IsDefined(this.m_input) {
            return;
        }
        // From the first use until the menu closes; it does nothing while nobody types.
        if !this.m_listening {
            this.m_listening = true;
            this.m_menu.RegisterToGlobalInputCallback(n"OnPreOnRelease", this, n"OnEarlyRelease");
        }
        if !this.m_input.IsFocused() {
            this.m_menu.RequestSetFocus(this.m_input.GetRootWidget());
        }
        this.m_typing = true;
        this.m_keep = true;
        this.HoldPreview(true);
    }

    // The player leaves the box, or the box goes away. The text stays.
    public func Leave() {
        // Also when the box was about to take a lost focus back (Restore).
        let leaving = this.m_keep || this.IsFocused();
        this.m_keep = false;
        this.m_typing = false;
        if leaving && IsDefined(this.m_menu) {
            this.m_menu.RequestSetFocus(null);
        }
        this.HoldPreview(false);
    }

    // The menu closes.
    public func Detach() {
        this.m_keep = false;
        this.m_typing = false;
        this.HoldPreview(false);
        if this.m_listening && IsDefined(this.m_menu) {
            this.m_menu.UnregisterFromGlobalInputCallback(n"OnPreOnRelease", this, n"OnEarlyRelease");
        }
        this.m_listening = false;
    }

    // The left mouse button went down (PadNav.reds). Outside the box, a drag on V must turn V
    // again. `leave`: the press already leaves the box, whatever its click does (some buttons
    // keep their click for themselves, so Swallow never hears of it).
    public func MouseDown(leave: Bool) {
        if !this.m_typing || !IsDefined(this.m_input) || this.m_input.IsHovered() {
            return;
        }
        if leave {
            this.Leave();
        } else {
            this.HoldPreview(false);
        }
    }

    // The game's own switch for V's preview, as its leave question uses it.
    private func HoldPreview(hold: Bool) {
        if Equals(this.m_previewHeld, hold) || !IsDefined(this.m_menu) {
            return;
        }
        this.m_previewHeld = hold;
        this.m_menu.CCUI_HoldPreviewInput(hold);
    }

    // The box lost focus. If the player didn't leave it, take the focus back on the next
    // frame (the menu queues it: asking from inside the focus change itself is too early).
    protected cb func OnFocusLost(e: ref<inkEvent>) -> Bool {
        if CCUI_KeepsSearchFocus(this.m_keep, this.IsOpen()) && IsDefined(this.m_menu) {
            this.m_menu.QueueEvent(CCUISearchFocusEvent.Create(this, false));
        }
        return false;
    }

    // A frame after the box lost focus; also from a key that found it lost.
    public func Restore() -> Bool {
        if !CCUI_KeepsSearchFocus(this.m_keep, this.IsOpen()) || !IsDefined(this.m_input) || !IsDefined(this.m_menu) {
            return false;
        }
        if !this.m_input.IsFocused() {
            this.m_menu.RequestSetFocus(this.m_input.GetRootWidget());
        }
        return true;
    }

    // Enter leaves the box, one event later: the same press can also arrive as a click on what is
    // under the pointer, before or after this, and must still find the box in use (Swallow).
    // Esc isn't handled here: its "back" does it in Swallow. One Esc press also sends other
    // actions (UI_Cancel, cancel, ...), and leaving on the raw key let the first of them end the
    // typing state, so the "back" after it closed the grid too (up to 1.1.1).
    protected cb func OnKey(event: ref<inkKeyInputEvent>) -> Bool {
        if Equals(event.GetAction(), EInputAction.IACT_Release) && Equals(event.GetKey(), EInputKey.IK_Enter)
            && IsDefined(this.m_menu) {
            this.m_menu.QueueEvent(CCUISearchFocusEvent.Create(this, true));
        }
        return false;
    }

    // Before any widget or the menu hears of a release: a key's is held back here, so the row or
    // button under the pointer doesn't act on a typed letter. Never a mouse button's: V's
    // preview waits for it to end a drag.
    protected cb func OnEarlyRelease(evt: ref<inkPointerEvent>) -> Bool {
        if !this.m_typing || evt.IsHandled() || evt.IsAction(n"mouse_left") || evt.IsAction(n"pan") || !CCUIPadInput.LastPressIsKey() {
            return false;
        }
        if this.Swallow(evt) {
            evt.Handle();
        }
        return false;
    }

    // True when the event is keyboard input for the box, which nothing else may act on. A click
    // outside the box leaves it and then works as usual. Called early (above) and again from the
    // menu's OnButtonRelease, for what isn't a key.
    public func Swallow(evt: ref<inkPointerEvent>) -> Bool {
        if !this.m_typing {
            return false;
        }
        if evt.IsAction(n"click") {
            // F and Enter also arrive as clicks.
            if CCUIPadInput.LastPressIsKey() {
                return true;
            }
            if !IsDefined(this.m_input) || !CCUI_IsInside(evt.GetTarget(), this.m_input.GetRootWidget()) {
                this.Leave();
            }
            return false;
        }
        if evt.IsAction(n"back") {
            CCUI_Log("back: left the search box");
            this.Leave();
            return true;
        }
        if !this.IsFocused() {
            // The box lost focus some other way. If the player never left it, take the focus
            // back and keep this key from the menu (R would randomize, F confirm).
            if this.Restore() {
                return true;
            }
            this.Leave();
            return false;
        }
        return true;
    }
}

// Queued on the menu, so it runs after the current input: the box takes a lost focus back, or the
// player leaves it.
public class CCUISearchFocusEvent extends Event {
    public let focus: wref<CCUISearchFocus>;
    public let leave: Bool;

    public static func Create(focus: ref<CCUISearchFocus>, leave: Bool) -> ref<CCUISearchFocusEvent> {
        let self = new CCUISearchFocusEvent();
        self.focus = focus;
        self.leave = leave;
        return self;
    }
}

// Whether a search box takes the focus back after losing it: only while the player is still in
// it (keep) and it is on screen.
public func CCUI_KeepsSearchFocus(keep: Bool, open: Bool) -> Bool {
    return keep && open;
}

// ---- the menu ----

@addMethod(characterCreationBodyMorphMenu)
protected cb func OnCCUISearchFocus(evt: ref<CCUISearchFocusEvent>) -> Bool {
    if IsDefined(evt.focus) && evt.focus.IsTyping() {
        if evt.leave {
            evt.focus.Leave();
        } else {
            evt.focus.Restore();
        }
    }
    return true;
}

@addMethod(characterCreationBodyMorphMenu)
public func CCUI_HoldPreviewInput(hold: Bool) {
    let preview = this.GetCharacterCustomizationSystem().GetPuppetPreviewGameController();
    if IsDefined(preview) {
        // Stays off while the game itself has the menu's input off (its leave question).
        preview.SetInputDisabled(hold || this.m_inputDisabled);
    }
}
