// Shared drawing helpers and the vanilla UI palette.
module CPUIImprovements.CharacterCreator

// Hard cap as a backstop in case the engine's overflow policy doesn't clip.
public func CCUI_Ellipsize(text: String, maxChars: Int32) -> String {
    if StrLen(text) <= maxChars {
        return text;
    }
    return StrLeft(text, maxChars - 3) + "...";
}

// Widgets named "<prefix><index>" carry their index in the name.
public func CCUI_IndexFromName(widget: wref<inkWidget>, prefix: String) -> Int32 {
    if !IsDefined(widget) {
        return -1;
    }
    let name = NameToString(widget.GetName());
    if !StrBeginsWith(name, prefix) {
        return -1;
    }
    return StringToInt(StrAfterFirst(name, prefix), -1);
}

// Whether `widget` is `ancestor` or inside it.
public func CCUI_IsInside(widget: wref<inkWidget>, ancestor: wref<inkWidget>) -> Bool {
    if !IsDefined(ancestor) {
        return false;
    }
    let depth = 0;
    while IsDefined(widget) && depth < 64 {
        if widget == ancestor {
            return true;
        }
        widget = widget.GetParentWidget();
        depth += 1;
    }
    return false;
}

// 1px-style outline made of four edges; returned canvas is named by the caller.
public func CCUI_AddFrame(parent: ref<inkCompoundWidget>, color: HDRColor, thickness: Float, opacity: Float) -> ref<inkCanvas> {
    let frame = new inkCanvas();
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetOpacity(opacity);

    let top = new inkRectangle();
    top.SetAnchor(inkEAnchor.TopFillHorizontaly);
    top.SetSize(Vector2(100.0, thickness));
    top.Reparent(frame);

    let bottom = new inkRectangle();
    bottom.SetAnchor(inkEAnchor.BottomFillHorizontaly);
    bottom.SetSize(Vector2(100.0, thickness));
    bottom.Reparent(frame);

    let left = new inkRectangle();
    left.SetAnchor(inkEAnchor.LeftFillVerticaly);
    left.SetSize(Vector2(thickness, 100.0));
    left.Reparent(frame);

    let right = new inkRectangle();
    right.SetAnchor(inkEAnchor.RightFillVerticaly);
    right.SetSize(Vector2(thickness, 100.0));
    right.Reparent(frame);

    CCUI_SetTint(frame, color);
    frame.Reparent(parent);
    return frame;
}

// Ink tint doesn't propagate to children (opacity does), so color a drawn
// shape by tinting the container and every widget inside it.
public func CCUI_SetTint(widget: wref<inkWidget>, color: HDRColor) {
    if !IsDefined(widget) {
        return;
    }
    widget.SetTintColor(color);
    let compound = widget as inkCompoundWidget;
    if IsDefined(compound) {
        let i = 0;
        while i < compound.GetNumChildren() {
            CCUI_SetTint(compound.GetWidgetByIndex(i), color);
            i += 1;
        }
    }
}

// The height of a box for one line of text: a line of the game's Rajdhani font is 1.276 times its
// size high, and a text with a DotsEnd overflow drops a line taller than its box.
public func CCUI_LineBox(size: Int32) -> Float = Cast<Float>(size) * 1.4

public func CCUI_MakeText(text: String, size: Int32, style: CName, color: HDRColor) -> ref<inkText> {
    let t = new inkText();
    t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    t.SetFontStyle(style);
    t.SetFontSize(size);
    t.SetTintColor(color);
    t.SetText(text);
    return t;
}

// Palette from base\gameplay\gui\common\main_colors.inkstyle (MainColors.*), read at run time
// (HudColors.reds) so the mod follows HUD Painter's colors; the values here are the fallbacks.
// PanelBg and Black have no MainColors match and stay fixed.
public func CCUI_Red() -> HDRColor = CCUI_HudColor(n"MainColors.Red", HDRColor(1.176, 0.381, 0.348, 1.0))
public func CCUI_ActiveRed() -> HDRColor = CCUI_HudColor(n"MainColors.ActiveRed", HDRColor(1.370, 0.444, 0.405, 1.0))
public func CCUI_MildRed() -> HDRColor = CCUI_HudColor(n"MainColors.MildRed", HDRColor(0.682, 0.231, 0.212, 1.0))
public func CCUI_DarkRed() -> HDRColor = CCUI_HudColor(n"MainColors.DarkRed", HDRColor(0.263, 0.086, 0.094, 1.0))
// Hover background: a shade between DarkRed and Red. It isn't read from the style file (its
// closest match there, Fullscreen_SecondaryBackground4, is a plain HUD color that presets may
// make white, which would hide the text on it); with the game's colors it's the original.
public func CCUI_HoverRed() -> HDRColor {
    let dark = CCUI_DarkRed();
    let red = CCUI_Red();
    let defaultDark = HDRColor(0.263, 0.086, 0.094, 1.0);
    let defaultRed = HDRColor(1.176, 0.381, 0.348, 1.0);
    if CCUI_SameColor(dark, defaultDark) && CCUI_SameColor(red, defaultRed) {
        return HDRColor(0.412, 0.086, 0.090, 1.0);
    }
    let t = 0.18;
    return HDRColor(dark.Red + (red.Red - dark.Red) * t, dark.Green + (red.Green - dark.Green) * t,
        dark.Blue + (red.Blue - dark.Blue) * t, 1.0);
}

public func CCUI_SameColor(a: HDRColor, b: HDRColor) -> Bool {
    return AbsF(a.Red - b.Red) < 0.005 && AbsF(a.Green - b.Green) < 0.005 && AbsF(a.Blue - b.Blue) < 0.005;
}
public func CCUI_PanelBg() -> HDRColor = HDRColor(0.055, 0.035, 0.050, 1.0)   // near Fullscreen_PrimaryBackgroundDarkest, red-shifted
public func CCUI_Blue() -> HDRColor = CCUI_HudColor(n"MainColors.Blue", HDRColor(0.369, 0.965, 1.0, 1.0))
public func CCUI_MildBlue() -> HDRColor = CCUI_HudColor(n"MainColors.MildBlue", HDRColor(0.204, 0.569, 0.592, 1.0))
public func CCUI_FaintBlue() -> HDRColor = CCUI_HudColor(n"MainColors.FaintBlue", HDRColor(0.090, 0.173, 0.180, 1.0))
public func CCUI_Gold() -> HDRColor = CCUI_HudColor(n"MainColors.Gold", HDRColor(1.119, 0.844, 0.257, 1.0))
public func CCUI_Black() -> HDRColor = HDRColor(0.0, 0.0, 0.0, 1.0)
