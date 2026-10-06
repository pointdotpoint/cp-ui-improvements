// The HUD's colors from HUD Painter (Nexus 14935), for the mod's palette (Style.reds): its active
// preset's MainColors.* values, read each time the appearance menu builds its list. Without HUD
// Painter (or before a read) the palette keeps its built-in colors, the game's own.
// The colors can't be read from main_colors.inkstyle itself: once the game has loaded it, the
// resource's style list is empty (HUD Painter keeps its own copy, taken when the file loads).
module CPUIImprovements.CharacterCreator
@if(ModuleExists("HudPainter"))
import HudPainter.*

@if(ModuleExists("HudPainter"))
public func CCUI_HudPainterInstalled() -> Bool = true
@if(!ModuleExists("HudPainter"))
public func CCUI_HudPainterInstalled() -> Bool = false

// The active preset's HUD colors (the default theme's, not Johnny's).
@if(ModuleExists("HudPainter"))
public func CCUI_ReadHudPainter(target: ref<CCUIHudColors>) {
    let storage = HudPainterStorage.Get();
    if !IsDefined(storage) {
        return;
    }
    for item in storage.GetActivePresetData() {
        if IsDefined(item) && Equals(item.type, HudPainterColorType.Default) {
            target.Add(StringToName(item.name), item.customColor);
        }
    }
}
@if(!ModuleExists("HudPainter"))
public func CCUI_ReadHudPainter(target: ref<CCUIHudColors>) {}

public class CCUIHudColors extends ScriptableService {
    private let m_names: array<CName>;
    private let m_colors: array<HDRColor>;
    private let m_loaded: Bool;

    public static func Get() -> ref<CCUIHudColors> {
        return GameInstance.GetScriptableServiceContainer()
            .GetService(n"CPUIImprovements.CharacterCreator.CCUIHudColors") as CCUIHudColors;
    }

    // Reads HUD Painter's active preset again (it may have changed since). Only from the menu
    // (MenuHooks.reds InitializeList), never from the service's OnLoad, which runs before the
    // game's systems are up.
    public func Refresh() {
        if !CCUI_HudPainterInstalled() {
            return;
        }
        ArrayClear(this.m_names);
        ArrayClear(this.m_colors);
        CCUI_ReadHudPainter(this);
        this.m_loaded = ArraySize(this.m_names) > 0;
        if !this.m_loaded {
            CCUI_Info("hud colors: HUD Painter's active preset couldn't be read, built-in colors");
            return;
        }
        let red = this.GetColor(n"MainColors.Red", HDRColor(-1.0, -1.0, -1.0, -1.0));
        CCUI_Log(s"hud colors: \(ArraySize(this.m_names)) colors from HUD Painter, MainColors.Red \(red.Red) \(red.Green) \(red.Blue)");
    }

    public func Add(name: CName, color: HDRColor) {
        ArrayPush(this.m_names, name);
        ArrayPush(this.m_colors, color);
    }

    public func GetColor(name: CName, fallback: HDRColor) -> HDRColor {
        if !this.m_loaded {
            return fallback;
        }
        let i = ArrayFindFirst(this.m_names, name);
        return i >= 0 ? this.m_colors[i] : fallback;
    }
}

// A MainColors.* color of the HUD, or the fallback.
public func CCUI_HudColor(name: CName, fallback: HDRColor) -> HDRColor {
    let colors = CCUIHudColors.Get();
    return IsDefined(colors) ? colors.GetColor(name, fallback) : fallback;
}
