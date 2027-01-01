// Turns a "Selector" row (hairstyle, nose, tattoos, ...) into the vanilla gallery look
// used by Skin Tone / Hair Color: < [grid] > with a clickable middle button.
// Layout values come from the 'ColorPicker' library item in
// base\gameplay\gui\fullscreen\main_menu\character_creation_step_2.inkwidget.
module CPUIImprovements.CharacterCreator
import Codeware.UI.*

// The row has its grid now (its ▦ shows).
@addField(characterCreationBodyMorphOption)
private let m_ccuiGallery: Bool;

@addField(characterCreationBodyMorphOption)
private let m_ccuiGridHovered: Bool;

@addField(characterCreationBodyMorphOption)
private let m_ccuiMenu: wref<characterCreationBodyMorphMenu>;

// Vanilla's layout, put back when the row loses its grid.
@addField(characterCreationBodyMorphOption)
private let m_ccuiLeftWidth: Float;

@addField(characterCreationBodyMorphOption)
private let m_ccuiRightWidth: Float;

@addField(characterCreationBodyMorphOption)
private let m_ccuiMiddleHeight: Float;

@addField(characterCreationBodyMorphOption)
private let m_ccuiArrowsMargin: inkMargin;

// Every Selector row reports the options it gets from here on.
@addMethod(characterCreationBodyMorphOption)
public func CCUI_Track(menu: ref<characterCreationBodyMorphMenu>) {
    this.m_ccuiMenu = menu;
}

@addMethod(characterCreationBodyMorphOption)
public func CCUI_HasGrid() -> Bool {
    return this.m_ccuiGallery;
}

// How many entries the row can step through now: none once vanilla took its option away
// (ResetOption clears the infos but keeps the option).
@addMethod(characterCreationBodyMorphOption)
public func CCUI_EntriesNow() -> Int32 {
    if IsDefined(this.m_morphInfo) {
        return CCUI_EntryCount(this.m_morphInfo);
    }
    if IsDefined(this.m_switcherInfo) {
        return CCUI_EntryCount(this.m_switcherInfo);
    }
    if IsDefined(this.m_appearanceInfo) {
        return CCUI_EntryCount(this.m_appearanceInfo);
    }
    return 0;
}

@wrapMethod(characterCreationBodyMorphOption)
public final func SetOption(const option: wref<CharacterCustomizationOption>) -> Void {
    wrappedMethod(option);
    if IsDefined(this.m_ccuiMenu) {
        this.m_ccuiMenu.CCUI_OnRowOption(this);
    }
}

@wrapMethod(characterCreationBodyMorphOption)
public final func ResetOption() -> Void {
    wrappedMethod();
    if IsDefined(this.m_ccuiMenu) {
        this.m_ccuiMenu.CCUI_OnRowOption(this);
    }
}

// Shows the row as ◁ ▦ ▷ or as vanilla's ◁ ▷.
@addMethod(characterCreationBodyMorphOption)
public func CCUI_SetGallery(on: Bool) {
    if Equals(this.m_ccuiGallery, on) {
        return;
    }
    let root = this.GetRootCompoundWidget();
    let left = root.GetWidget(n"hitAreaLeft");
    let right = root.GetWidget(n"hitAreaRight");
    // Not in vanilla's row: Appearance Change Unlocker brings its own copy of the row, with an
    // invisible area over the name (100 x 170) that reaches 38 units into the ▦ and takes its clicks.
    let middle = root.GetWidget(n"hitAreaMiddle");
    let arrows = root.GetWidget(n"arrows");
    let btn = root.GetWidget(n"ccuiGridButton");
    this.m_ccuiGallery = on;
    if !on {
        this.m_ccuiGridHovered = false;
        if IsDefined(btn) {
            btn.SetVisible(false);
        }
        if IsDefined(left) {
            left.SetWidth(this.m_ccuiLeftWidth);
        }
        if IsDefined(right) {
            right.SetWidth(this.m_ccuiRightWidth);
        }
        if IsDefined(middle) {
            middle.SetHeight(this.m_ccuiMiddleHeight);
        }
        if IsDefined(arrows) {
            arrows.SetMargin(this.m_ccuiArrowsMargin);
        }
        inkImageRef.SetTexturePart(this.m_selectorTexture, CCUI_OptionPart(inkImageRef.GetTexturePart(this.m_selectorTexture)));
        inkImageRef.SetTexturePart(this.m_arrowsTexture, CCUI_OptionPart(inkImageRef.GetTexturePart(this.m_arrowsTexture)));
        return;
    }
    if IsDefined(left) {
        this.m_ccuiLeftWidth = left.GetWidth();
        left.SetWidth(300.0);
    }
    if IsDefined(right) {
        this.m_ccuiRightWidth = right.GetWidth();
        right.SetWidth(310.0);
    }
    if IsDefined(middle) {
        this.m_ccuiMiddleHeight = middle.GetHeight();
        middle.SetHeight(132.0);    // down to the ▦: row 204 - button 72
    }
    if IsDefined(arrows) {
        this.m_ccuiArrowsMargin = arrows.GetMargin();
        arrows.SetMargin(inkMargin(0.0, 0.0, 0.0, 15.0));
    }
    if IsDefined(btn) {
        btn.SetVisible(true);
    } else {
        this.CCUI_AddGridButton(root);
    }
    this.CCUI_Remap();
}

@addMethod(characterCreationBodyMorphOption)
private func CCUI_AddGridButton(root: ref<inkCompoundWidget>) {
    let btn = new inkCanvas();
    btn.SetName(n"ccuiGridButton");
    btn.SetAnchor(inkEAnchor.BottomCenter);
    btn.SetAnchorPoint(Vector2(0.5, 1.0));
    btn.SetSize(Vector2(290.0, 72.0));
    btn.SetInteractive(true);

    // Near-invisible fill so the area is hit-testable; the grid glyph comes from the arrows texture.
    let hit = new inkRectangle();
    hit.SetAnchor(inkEAnchor.Fill);
    hit.SetOpacity(0.01);
    hit.Reparent(btn);

    btn.RegisterToCallback(n"OnRelease", this, n"CCUI_OnGridButtonRelease");
    btn.RegisterToCallback(n"OnHoverOver", this, n"CCUI_OnGridHoverOver");
    btn.RegisterToCallback(n"OnHoverOut", this, n"CCUI_OnGridHoverOut");
    btn.Reparent(root);

    // The row under the pointer / pad highlight, for the pad's A (PadNav.reds).
    root.RegisterToCallback(n"OnEnter", this, n"CCUI_OnRowEnter");
    root.RegisterToCallback(n"OnLeave", this, n"CCUI_OnRowLeave");

    // A row minimized before it got its grid: the new button must hide with the rest.
    if IsDefined(this.m_ccuiMenu) {
        this.m_ccuiMenu.CCUI_AdoptIntoCollapse(root, btn);
    }
}

@addMethod(characterCreationBodyMorphOption)
protected cb func CCUI_OnRowEnter(e: ref<inkPointerEvent>) -> Bool {
    if IsDefined(this.m_ccuiMenu) {
        this.m_ccuiMenu.CCUI_SetHoveredRow(this, true);
    }
    return false;
}

@addMethod(characterCreationBodyMorphOption)
protected cb func CCUI_OnRowLeave(e: ref<inkPointerEvent>) -> Bool {
    if IsDefined(this.m_ccuiMenu) {
        this.m_ccuiMenu.CCUI_SetHoveredRow(this, false);
    }
    return false;
}

// The option whose grid the pad's A opens on this row, or null: not while the row is hidden,
// disabled or minimized, and not on its ◁ / ▷ or ▦ (A clicks those as it would anyway).
@addMethod(characterCreationBodyMorphOption)
public func CCUI_PadGridOption() -> wref<CharacterCustomizationOption> {
    if !this.m_ccuiGallery || !this.m_isVisible || this.m_inputDisabled || this.m_ccuiGridHovered
        || this.IsPrevOrNextBtnHoveredOver() {
        return null;
    }
    let btn = this.GetRootCompoundWidget().GetWidget(n"ccuiGridButton");
    if !IsDefined(btn) || !btn.IsInteractive() {
        return null;
    }
    return this.m_selectorOption;
}

// Opens the grid for this row's own option.
@addMethod(characterCreationBodyMorphOption)
protected cb func CCUI_OnGridButtonRelease(e: ref<inkPointerEvent>) -> Bool {
    if !e.IsAction(n"click") || CCUI_IsHeldBack(e) || !this.m_isVisible || !IsDefined(this.m_ccuiMenu) {
        return false;
    }
    this.PlaySound(n"Button", n"OnPress");
    this.m_ccuiMenu.CCUI_OpenFor(this.m_selectorOption, this);
    e.Handle();
    return true;
}

// The entry the row shows and ◁ ▷ step from (-1 while the row has nothing to choose).
@addMethod(characterCreationBodyMorphOption)
public func CCUI_SelectedIndex() -> Int32 {
    return this.m_currSelectorIndex;
}

// Jumps the row to an entry exactly as ◁ ▷ step it: vanilla's setter updates the label and the
// index, then calls OnSliderChange, where the menu applies it. False if the row can't take it.
@addMethod(characterCreationBodyMorphOption)
public func CCUI_Select(index: Int32) -> Bool {
    if IsDefined(this.m_morphInfo) {
        if !CCUI_CanSelect(index, ArraySize(this.m_morphInfo.morphNames)) {
            return false;
        }
        this.SetSelectedMorphName(this.m_morphInfo, index);
        return true;
    }
    if IsDefined(this.m_switcherInfo) {
        if !CCUI_CanSelect(index, ArraySize(this.m_switcherInfo.options)) {
            return false;
        }
        this.SetSelectedSwitcherOption(this.m_switcherInfo, index);
        return true;
    }
    if IsDefined(this.m_appearanceInfo) {
        if !CCUI_CanSelect(index, ArraySize(this.m_appearanceInfo.definitions)) {
            return false;
        }
        this.SetSelectedAppearanceDefinition(this.m_appearanceInfo, index);
        return true;
    }
    return false;
}

// Swap the textures vanilla just set (cell_option_* / arrow*) for the gallery variants.
@addMethod(characterCreationBodyMorphOption)
private func CCUI_Remap() {
    if !this.m_ccuiGallery {
        return;
    }
    if this.m_ccuiGridHovered && this.m_isVisible {
        inkImageRef.SetTexturePart(this.m_selectorTexture, n"cell_gallery_centre");
        inkImageRef.SetTexturePart(this.m_arrowsTexture, n"arrow_gal_centre");
        return;
    }
    inkImageRef.SetTexturePart(this.m_selectorTexture, CCUI_GalleryPart(inkImageRef.GetTexturePart(this.m_selectorTexture)));
    inkImageRef.SetTexturePart(this.m_arrowsTexture, CCUI_GalleryPart(inkImageRef.GetTexturePart(this.m_arrowsTexture)));
}

// The three-part (gallery) twin of a two-part row texture; any other part as it is.
public func CCUI_GalleryPart(part: CName) -> CName {
    switch part {
        case n"arrows_idle":
            return n"arrow_gal_idle";
        case n"arrow_left":
            return n"arrow_gal_left";
        case n"arrow_right":
            return n"arrow_gal_right";
    }
    let name = NameToString(part);
    return StrBeginsWith(name, "cell_option_") ? StringToName("cell_gallery_" + StrAfterFirst(name, "cell_option_")) : part;
}

// And back. The ▦'s own hover parts have no twin and become the idle ones.
public func CCUI_OptionPart(part: CName) -> CName {
    switch part {
        case n"arrow_gal_idle":
        case n"arrow_gal_centre":
            return n"arrows_idle";
        case n"arrow_gal_left":
            return n"arrow_left";
        case n"arrow_gal_right":
            return n"arrow_right";
        case n"cell_gallery_centre":
            return n"cell_option_idle";
    }
    let name = NameToString(part);
    return StrBeginsWith(name, "cell_gallery_") ? StringToName("cell_option_" + StrAfterFirst(name, "cell_gallery_")) : part;
}

@addMethod(characterCreationBodyMorphOption)
protected cb func CCUI_OnGridHoverOver(e: ref<inkPointerEvent>) -> Bool {
    this.m_ccuiGridHovered = true;
    this.CCUI_Remap();
    return false;
}

@addMethod(characterCreationBodyMorphOption)
protected cb func CCUI_OnGridHoverOut(e: ref<inkPointerEvent>) -> Bool {
    this.m_ccuiGridHovered = false;
    if this.m_isVisible {
        inkImageRef.SetTexturePart(this.m_selectorTexture, n"cell_option_idle");
        inkImageRef.SetTexturePart(this.m_arrowsTexture, n"arrows_idle");
    }
    this.CCUI_Remap();
    return false;
}

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnHoverOverNext(e: ref<inkPointerEvent>) -> Bool {
    let r = wrappedMethod(e);
    this.CCUI_Remap();
    return r;
}

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnHoverOutNext(e: ref<inkPointerEvent>) -> Bool {
    let r = wrappedMethod(e);
    this.CCUI_Remap();
    return r;
}

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnHoverOverPrev(e: ref<inkPointerEvent>) -> Bool {
    let r = wrappedMethod(e);
    this.CCUI_Remap();
    return r;
}

@wrapMethod(characterCreationBodyMorphOption)
protected cb func OnHoverOutPrev(e: ref<inkPointerEvent>) -> Bool {
    let r = wrappedMethod(e);
    this.CCUI_Remap();
    return r;
}

@wrapMethod(characterCreationBodyMorphOption)
public final func SetInputDisabled(disabled: Bool) -> Void {
    wrappedMethod(disabled);
    this.CCUI_Remap();
}

@wrapMethod(characterCreationBodyMorphOption)
public final func RefreshView() -> Void {
    wrappedMethod();
    this.CCUI_Remap();
}
