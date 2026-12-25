// Grid overlay for one character-creator option (hairstyle, nose, tattoos, ...).
// Paged grid of every entry; clicking a tile applies it through the menu, the star favorites it.
// A search box filters the entries by name; a controller moves a focus over the tiles (see the
// controller section and PadNav.reds).
module CPUIImprovements.CharacterCreator
import Codeware.UI.*

// Page number buttons in the footer, at most (gaps included).
public func CCUI_PagerSlots() -> Int32 = 7

// The page numbers to show (0-based), -1 for a "..." gap: every page when they fit, else the
// first and last pages and the ones around the current page, always CCUI_PagerSlots() entries.
public func CCUI_PageSlots(count: Int32, current: Int32) -> array<Int32> {
    let slots: array<Int32>;
    let max = CCUI_PagerSlots();
    let i = 0;
    if count <= max {
        while i < count {
            ArrayPush(slots, i);
            i += 1;
        }
        return slots;
    }
    let cur = Max(0, Min(current, count - 1));
    if cur < max - 3 {
        // Near the start: 1 2 3 4 5 ... N
        while i < max - 2 {
            ArrayPush(slots, i);
            i += 1;
        }
        ArrayPush(slots, -1);
        ArrayPush(slots, count - 1);
    } else if cur > count - max + 2 {
        // Near the end: 1 ... N-4 N-3 N-2 N-1 N
        ArrayPush(slots, 0);
        ArrayPush(slots, -1);
        i = count - (max - 2);
        while i < count {
            ArrayPush(slots, i);
            i += 1;
        }
    } else {
        // In the middle: 1 ... c-1 c c+1 ... N
        ArrayPush(slots, 0);
        ArrayPush(slots, -1);
        i = cur - (max - 5) / 2;
        while i <= cur + (max - 5) / 2 {
            ArrayPush(slots, i);
            i += 1;
        }
        ArrayPush(slots, -1);
        ArrayPush(slots, count - 1);
    }
    return slots;
}

public class OptionGridOverlay extends inkCustomController {
    private let m_menu: wref<characterCreationBodyMorphMenu>;
    private let m_option: wref<CharacterCustomizationOption>;
    private let m_page: Int32;
    private let m_hovered: Int32;

    private let m_grid: wref<inkVerticalPanel>;
    private let m_title: wref<inkText>;
    private let m_info: wref<inkText>;
    private let m_toast: wref<inkHorizontalPanel>;
    private let m_prevBtn: wref<inkCanvas>;
    private let m_nextBtn: wref<inkCanvas>;
    private let m_pageNumbers: wref<inkHorizontalPanel>;
    // Page and page count the page numbers were last built for (see UpdatePager).
    private let m_pagerPage: Int32;
    private let m_pagerCount: Int32;
    private let m_favBtn: wref<inkCanvas>;
    private let m_toastIcon: wref<inkImage>;
    private let m_toastText: wref<inkText>;
    private let m_tiles: array<wref<inkCanvas>>;
    // Display order: favorites first (in list order), then the rest.
    private let m_order: array<Int32>;
    // What the pages show: m_order, filtered by the search.
    private let m_slots: array<Int32>;

    // Search filter (lowercase; empty = everything) and the box it's typed in.
    private let m_search: String;
    private let m_searchInput: ref<HubTextInput>;
    private let m_clearBtn: wref<inkCanvas>;
    private let m_settingSearchText: Bool;
    // Set when the box takes focus; the menu holds its own keys off while it's set (see
    // SwallowWhileTyping). Cleared one event late on Esc, so the Esc that leaves the box
    // doesn't also close the grid.
    private let m_typing: Bool;
    // The player put the focus in the search box and hasn't left it (Esc, Enter, a click
    // elsewhere, closing the grid). If the box loses focus while this is set, something else
    // took it (another mod clearing the menu's focus) and the box takes it back.
    private let m_keepSearchFocus: Bool;

    // Controller: a tile has the pad's focus (drawn as hovered), by its place on the page.
    // See PadStart / PadMove.
    private let m_padActive: Bool;
    private let m_padIndex: Int32;
    private let m_padHint: wref<inkText>;
    // The pointer is on a footer button: A clicks it there, so the pad doesn't apply too.
    private let m_pointerOnButton: Bool;

    private let m_cols: Int32;
    private let m_rows: Int32;
    private let m_tileW: Float;
    private let m_tileH: Float;
    private let m_gap: Float;

    public static func Create(menu: ref<characterCreationBodyMorphMenu>) -> ref<OptionGridOverlay> {
        let self = new OptionGridOverlay();
        self.m_menu = menu;
        self.m_hovered = -1;
        // Layout in the 3840x2160 authoring space the creator uses.
        self.m_cols = 3;
        self.m_rows = 9;
        self.m_tileW = 400.0;
        self.m_tileH = 120.0;
        self.m_gap = 14.0;
        self.CreateInstance();
        return self;
    }

    protected cb func OnCreate() {
        let root = new inkCanvas();
        root.SetName(n"CCUIOptionGrid");
        root.SetAnchor(inkEAnchor.Fill);
        root.SetVisible(false);

        // Swallows clicks so they don't reach the option list underneath.
        let backdrop = new inkRectangle();
        backdrop.SetName(n"backdrop");
        backdrop.SetAnchor(inkEAnchor.Fill);
        backdrop.SetTintColor(CCUI_Black());
        backdrop.SetOpacity(0.45);
        backdrop.SetInteractive(true);
        backdrop.RegisterToCallback(n"OnRelease", this, n"OnBackdropRelease");
        backdrop.Reparent(root);

        let contentW = Cast<Float>(this.m_cols) * this.m_tileW + Cast<Float>(this.m_cols - 1) * this.m_gap;
        let gridH = Cast<Float>(this.m_rows) * (this.m_tileH + this.m_gap);
        let panelW = contentW + 80.0;
        // Header (140) + grid + toast line (~60) + footer (~86) + padding (72).
        let panelH = 140.0 + gridH + 60.0 + 86.0 + 72.0;

        // Right side, over the option list, below "CUSTOMIZE YOUR LOOK" and above BACK/CONFIRM.
        let panel = new inkCanvas();
        panel.SetName(n"panel");
        panel.SetAnchor(inkEAnchor.TopRight);
        panel.SetAnchorPoint(Vector2(1.0, 0.0));
        panel.SetMargin(inkMargin(0.0, 250.0, 110.0, 0.0));
        panel.SetSize(Vector2(panelW, panelH));
        panel.SetInteractive(true);
        // Mouse wheel pages the grid. The wheel is a relative input; OnAxis too, in case it
        // arrives as an axis.
        panel.RegisterToCallback(n"OnRelative", this, n"OnPanelAxis");
        panel.RegisterToCallback(n"OnAxis", this, n"OnPanelAxis");
        panel.Reparent(root);

        let panelBg = new inkRectangle();
        panelBg.SetAnchor(inkEAnchor.Fill);
        panelBg.SetTintColor(CCUI_PanelBg());
        panelBg.SetOpacity(0.96);
        panelBg.Reparent(panel);

        CCUI_AddFrame(panel, CCUI_MildRed(), 2.0, 0.8);

        let accent = new inkRectangle();
        accent.SetAnchor(inkEAnchor.TopFillHorizontaly);
        accent.SetSize(Vector2(100.0, 5.0));
        accent.SetTintColor(CCUI_Red());
        accent.Reparent(panel);

        let content = new inkVerticalPanel();
        content.SetAnchor(inkEAnchor.Fill);
        content.SetMargin(inkMargin(40.0, 36.0, 40.0, 36.0));
        content.Reparent(panel);

        // Header: title with the page info below it on the left, the search box on the right.
        let header = new inkCanvas();
        header.SetSize(Vector2(contentW, 120.0));
        header.SetMargin(inkMargin(0.0, 0.0, 0.0, 20.0));
        header.Reparent(content);

        let textW = contentW - 600.0;
        let title = CCUI_MakeText("", 56, n"Semi-Bold", CCUI_Red());
        title.SetLetterCase(textLetterCase.UpperCase);
        title.SetAnchor(inkEAnchor.TopLeft);
        title.SetFitToContent(false);
        title.SetSize(Vector2(textW, CCUI_LineBox(56)));
        title.SetOverflowPolicy(textOverflowPolicy.DotsEnd);
        title.Reparent(header);

        let info = CCUI_MakeText("", 28, n"Medium", CCUI_MildRed());
        info.SetAnchor(inkEAnchor.TopLeft);
        info.SetMargin(inkMargin(0.0, 76.0, 0.0, 0.0));
        info.SetFitToContent(false);
        info.SetSize(Vector2(textW, 40.0));
        info.SetOverflowPolicy(textOverflowPolicy.DotsEnd);
        info.Reparent(header);

        // Always-visible search box (Codeware's text input). While it has focus, the menu's own
        // keys are held off (SwallowWhileTyping), so letters only type.
        let search = new inkHorizontalPanel();
        search.SetAnchor(inkEAnchor.CenterRight);
        search.SetAnchorPoint(Vector2(1.0, 0.5));
        search.Reparent(header);
        let searchInput = HubTextInput.Create();
        searchInput.SetName(n"ccuiSearchInput");
        searchInput.SetDefaultText("SEARCH");
        searchInput.SetLetterCase(textLetterCase.UpperCase);
        searchInput.SetMaxLength(40);
        searchInput.SetWidth(440.0);
        searchInput.Reparent(search);
        let searchRoot = searchInput.GetRootWidget();
        searchRoot.SetHeight(76.0);
        searchInput.RegisterToCallback(n"OnInput", this, n"OnSearchInput");
        searchRoot.RegisterToCallback(n"OnRelease", this, n"OnSearchBoxRelease");
        searchRoot.RegisterToCallback(n"OnInputKey", this, n"OnSearchKey");
        searchRoot.RegisterToCallback(n"OnFocusLost", this, n"OnSearchFocusLost");
        // X clears the search; hidden without one, keeping its place so the box doesn't move.
        let clearBtn = this.MakeButton(n"btn_clear", "X", n"OnClearSearchRelease", 76.0);
        clearBtn.SetMargin(inkMargin(16.0, 0.0, 0.0, 0.0));
        clearBtn.SetAffectsLayoutWhenHidden(true);
        clearBtn.SetVisible(false);
        clearBtn.Reparent(search);

        let grid = new inkVerticalPanel();
        grid.SetName(n"grid");
        grid.SetSize(Vector2(contentW, gridH));
        grid.Reparent(content);

        // Toast line: favorite added/removed, fades out on its own. The controller's buttons are
        // listed at its right while the pad drives the grid.
        let toastLine = new inkCanvas();
        toastLine.SetSize(Vector2(contentW, 48.0));
        toastLine.SetMargin(inkMargin(0.0, 6.0, 0.0, 6.0));
        toastLine.Reparent(content);

        let toast = new inkHorizontalPanel();
        toast.SetName(n"toast");
        toast.SetAnchor(inkEAnchor.CenterLeft);
        toast.SetAnchorPoint(Vector2(0.0, 0.5));
        toast.SetOpacity(0.0);
        toast.Reparent(toastLine);

        let toastIcon = new inkImage();
        toastIcon.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\atlas_nameplate.inkatlas");
        toastIcon.SetTexturePart(n"icon_star");
        toastIcon.SetSize(Vector2(36.0, 36.0));
        toastIcon.SetVAlign(inkEVerticalAlign.Center);
        toastIcon.SetMargin(inkMargin(0.0, 0.0, 14.0, 0.0));
        toastIcon.Reparent(toast);

        let toastText = CCUI_MakeText("", 32, n"Medium", CCUI_Gold());
        toastText.SetVAlign(inkEVerticalAlign.Center);
        toastText.Reparent(toast);

        let padHint = CCUI_MakeText("", 24, n"Medium", CCUI_MildRed());
        padHint.SetAnchor(inkEAnchor.CenterRight);
        padHint.SetAnchorPoint(Vector2(1.0, 0.5));
        padHint.SetVisible(false);
        padHint.Reparent(toastLine);

        // Footer: paging (arrows around the page numbers) on the left; favorite star and CLOSE
        // on the right.
        let footer = new inkCanvas();
        footer.SetSize(Vector2(contentW, 76.0));
        footer.SetMargin(inkMargin(0.0, 10.0, 0.0, 0.0));
        footer.Reparent(content);
        let pager = new inkHorizontalPanel();
        pager.SetAnchor(inkEAnchor.CenterLeft);
        pager.SetAnchorPoint(Vector2(0.0, 0.5));
        pager.Reparent(footer);
        let prevBtn = this.MakeButton(n"btn_prev", "<", n"OnPrevRelease", 76.0);
        prevBtn.SetMargin(inkMargin(0.0, 0.0, 12.0, 0.0));
        prevBtn.Reparent(pager);
        let pageNumbers = new inkHorizontalPanel();
        pageNumbers.Reparent(pager);
        let nextBtn = this.MakeButton(n"btn_next", ">", n"OnNextRelease", 76.0);
        nextBtn.SetMargin(inkMargin(0.0, 0.0, 0.0, 0.0));
        nextBtn.Reparent(pager);
        let actions = new inkHorizontalPanel();
        actions.SetAnchor(inkEAnchor.CenterRight);
        actions.SetAnchorPoint(Vector2(1.0, 0.5));
        actions.Reparent(footer);
        // Star: favorite/unfavorite the entry currently applied (see UpdateFavButton).
        let favBtn = this.MakeButton(n"btn_fav", "", n"OnFavCurrentRelease", 90.0);
        let favStar = new inkImage();
        favStar.SetName(n"favStar");
        favStar.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\atlas_nameplate.inkatlas");
        favStar.SetTexturePart(n"icon_star");
        favStar.SetAnchor(inkEAnchor.Centered);
        favStar.SetAnchorPoint(Vector2(0.5, 0.5));
        favStar.SetSize(Vector2(44.0, 44.0));
        favStar.Reparent(favBtn);
        favBtn.Reparent(actions);
        let closeBtn = this.MakeButton(n"btn_close", "CLOSE", n"OnCloseRelease", 220.0);
        closeBtn.SetMargin(inkMargin(0.0, 0.0, 0.0, 0.0));
        closeBtn.Reparent(actions);

        this.m_favBtn = favBtn;
        this.m_prevBtn = prevBtn;
        this.m_nextBtn = nextBtn;
        this.m_pageNumbers = pageNumbers;
        this.m_pagerPage = -1;
        this.m_pagerCount = -1;
        this.m_padHint = padHint;

        this.m_grid = grid;
        this.m_title = title;
        this.m_info = info;
        this.m_searchInput = searchInput;
        this.m_clearBtn = clearBtn;
        this.m_toast = toast;
        this.m_toastIcon = toastIcon;
        this.m_toastText = toastText;

        this.SetRootWidget(root);
    }

    // ---- public API used by the menu ----

    public func IsOpen() -> Bool {
        return IsDefined(this.GetRootWidget()) && this.GetRootWidget().IsVisible();
    }

    // The option the grid shows, while it's open.
    public func IsOpenFor(key: CName) -> Bool {
        return this.IsOpen() && IsDefined(this.m_option) && Equals(CCUI_RowKeyOf(this.m_option.info), key);
    }

    public func Open(option: wref<CharacterCustomizationOption>) {
        this.m_option = option;
        let count = this.GetCount();
        CCUI_Log(s"open \(NameToString(CCUI_RowKeyOf(option.info))): \(count) entries, current=\(this.GetCurrent())");
        if count <= 0 {
            return;
        }
        this.m_title.SetText(CCUI_Title(option.info));
        this.m_toast.StopAllAnimations();
        this.m_toast.SetOpacity(0.0);
        this.m_hovered = -1;
        this.m_pointerOnButton = false;
        // A search is for one row: another row starts unfiltered.
        this.SetSearchText("");
        this.BuildOrder();
        this.m_page = Min(Max(0, this.DisplayPos(this.GetCurrent())) / this.PageSize(), this.PageCount() - 1);
        this.Rebuild();
        this.GetRootWidget().SetVisible(true);
    }

    public func Close() {
        this.BlurSearch();
        this.m_typing = false;
        this.PadStop();
        this.GetRootWidget().SetVisible(false);
        this.m_hovered = -1;
    }

    // Called when the system reports a new option state (after an apply).
    public func Refresh(option: wref<CharacterCustomizationOption>) {
        this.m_option = option;
        if this.IsOpen() {
            this.RestyleTiles();
            this.UpdateInfo();
        }
    }

    // ---- data helpers ----

    private func GetInfo() -> ref<gameuiCharacterCustomizationInfo> {
        return IsDefined(this.m_option) ? this.m_option.info : null;
    }

    private func GetCount() -> Int32 {
        let info = this.GetInfo();
        return IsDefined(info) ? CCUI_EntryCount(info) : 0;
    }

    private func GetCurrent() -> Int32 {
        let optionIndex = IsDefined(this.m_option) ? Cast<Int32>(this.m_option.currIndex) : -1;
        let rowIndex = IsDefined(this.m_menu) ? this.m_menu.CCUI_ActiveRowIndex() : -1;
        return CCUI_CurrentIndex(rowIndex, optionIndex, this.GetCount());
    }

    private func PageSize() -> Int32 {
        return this.m_cols * this.m_rows;
    }

    private func PageCount() -> Int32 {
        let count = ArraySize(this.m_slots);
        return count <= 0 ? 1 : (count - 1) / this.PageSize() + 1;
    }

    // Favorites first, then the rest; then the search filter (see FilterSlots).
    private func BuildOrder() {
        ArrayClear(this.m_order);
        let info = this.GetInfo();
        let favs = OptionFavorites.Get();
        let count = this.GetCount();
        let rest: array<Int32>;
        let i = 0;
        while i < count {
            if IsDefined(favs) && favs.Has(CCUI_FavoriteKey(info, i)) {
                ArrayPush(this.m_order, i);
            } else {
                ArrayPush(rest, i);
            }
            i += 1;
        }
        for index in rest {
            ArrayPush(this.m_order, index);
        }
        this.FilterSlots();
    }

    // Keeps the entries whose display or internal name contains the search text
    // (case-insensitive), in display order.
    private func FilterSlots() {
        ArrayClear(this.m_slots);
        let info = this.GetInfo();
        for index in this.m_order {
            if StrLen(this.m_search) == 0 || CCUI_MatchesSearch(info, index, this.m_search) {
                ArrayPush(this.m_slots, index);
            }
        }
    }

    private func DisplayPos(index: Int32) -> Int32 {
        return ArrayFindFirst(this.m_slots, index);
    }

    private func IsFavorite(index: Int32) -> Bool {
        let info = this.GetInfo();
        let favs = OptionFavorites.Get();
        return IsDefined(info) && IsDefined(favs) && index >= 0 && index < this.GetCount()
            && favs.Has(CCUI_FavoriteKey(info, index));
    }

    // ---- search ----

    public func IsSearchFocused() -> Bool {
        return IsDefined(this.m_searchInput) && this.m_searchInput.IsFocused();
    }

    public func FocusSearch() {
        if IsDefined(this.m_searchInput) && !this.m_searchInput.IsFocused() && IsDefined(this.m_menu) {
            this.m_menu.RequestSetFocus(this.m_searchInput.GetRootWidget());
        }
        this.m_typing = true;
        this.m_keepSearchFocus = true;
        this.PadStop();
    }

    // The player leaves the box.
    public func BlurSearch() {
        // Also when the box was about to take a lost focus back (RestoreSearchFocus).
        let leaving = this.m_keepSearchFocus || this.IsSearchFocused();
        this.m_keepSearchFocus = false;
        if leaving && IsDefined(this.m_menu) {
            this.m_menu.RequestSetFocus(null);
        }
    }

    // The box lost focus. If the player didn't leave it, take the focus back on the next
    // frame (the menu queues it: asking from inside the focus change itself is too early).
    protected cb func OnSearchFocusLost(e: ref<inkEvent>) -> Bool {
        if CCUI_KeepsSearchFocus(this.m_keepSearchFocus, this.IsOpen()) && IsDefined(this.m_menu) {
            this.m_menu.QueueEvent(new CCUISearchRefocusEvent());
        }
        return false;
    }

    // From the menu, a frame after the box lost focus; also from a key that found it lost.
    public func RestoreSearchFocus() -> Bool {
        if !CCUI_KeepsSearchFocus(this.m_keepSearchFocus, this.IsOpen()) || !IsDefined(this.m_searchInput)
            || !IsDefined(this.m_menu) {
            return false;
        }
        if !this.m_searchInput.IsFocused() {
            this.m_menu.RequestSetFocus(this.m_searchInput.GetRootWidget());
        }
        return true;
    }

    // From the menu's OnButtonRelease while the grid is open: true when the event is keyboard
    // input for the box, which the menu must not act on (letters, Esc). A click outside the box
    // leaves it and then works as usual.
    public func SwallowWhileTyping(evt: ref<inkPointerEvent>) -> Bool {
        if !this.m_typing {
            return false;
        }
        if evt.IsAction(n"click") {
            if !CCUI_IsInside(evt.GetTarget(), this.m_searchInput.GetRootWidget()) {
                this.BlurSearch();
                this.m_typing = false;
            }
            return false;
        }
        if evt.IsAction(n"back") {
            // Esc leaves the box (and keeps the filter); it doesn't close the grid.
            CCUI_Log("back: left the search box");
            this.BlurSearch();
            this.m_typing = false;
            return true;
        }
        if !this.IsSearchFocused() {
            // The box lost focus some other way. If the player never left it, take the focus
            // back and keep this key from the menu (R would randomize, F confirm).
            if this.RestoreSearchFocus() {
                return true;
            }
            this.m_typing = false;
            return false;
        }
        return true;
    }

    // Sets the box's text without filtering again from its change callback.
    private func SetSearchText(text: String) {
        this.m_search = StrLower(CCUI_Trim(text));
        if IsDefined(this.m_searchInput) && NotEquals(this.m_searchInput.GetText(), text) {
            this.m_settingSearchText = true;
            this.m_searchInput.SetText(text);
            this.m_settingSearchText = false;
        }
    }

    // Filter the grid (empty text shows everything), from the first page.
    private func SetSearch(text: String) {
        this.m_search = StrLower(CCUI_Trim(text));
        this.m_hovered = -1;
        this.FilterSlots();
        this.m_page = 0;
        this.Rebuild();
    }

    // ---- building ----

    private func Rebuild() {
        this.m_grid.RemoveAllChildren();
        ArrayClear(this.m_tiles);

        let first = this.m_page * this.PageSize();
        let last = Min(first + this.PageSize(), ArraySize(this.m_slots));

        let row: ref<inkHorizontalPanel>;
        let i = first;
        while i < last {
            if (i - first) % this.m_cols == 0 {
                row = new inkHorizontalPanel();
                row.SetMargin(inkMargin(0.0, 0.0, 0.0, this.m_gap));
                row.Reparent(this.m_grid);
            }
            let tile = this.MakeTile(this.m_slots[i]);
            tile.Reparent(row);
            ArrayPush(this.m_tiles, tile);
            i += 1;
        }

        if ArraySize(this.m_slots) == 0 && StrLen(this.m_search) > 0 {
            let none = CCUI_MakeText(s"No matches for \"\(this.m_search)\"", 36, n"Medium", CCUI_MildRed());
            none.SetMargin(inkMargin(8.0, 20.0, 0.0, 0.0));
            none.Reparent(this.m_grid);
        }

        this.PadApply();
        this.RestyleTiles();
        this.UpdateInfo();
    }

    private func MakeTile(index: Int32) -> ref<inkCanvas> {
        let info = this.GetInfo();
        let textW = this.m_tileW - 40.0;
        let labelW = textW; // narrowed for the star in RestyleTiles when the entry is a favorite

        let tile = new inkCanvas();
        tile.SetName(StringToName(s"grid_tile_\(index)"));
        tile.SetSize(Vector2(this.m_tileW, this.m_tileH));
        tile.SetMargin(inkMargin(0.0, 0.0, this.m_gap, 0.0));
        tile.SetInteractive(true);

        let bg = new inkRectangle();
        bg.SetName(n"bg");
        bg.SetAnchor(inkEAnchor.Fill);
        bg.Reparent(tile);

        let frame = CCUI_AddFrame(tile, CCUI_MildRed(), 2.0, 0.7);
        frame.SetName(n"frame");

        let bar = new inkRectangle();
        bar.SetName(n"bar");
        bar.SetAnchor(inkEAnchor.LeftFillVerticaly);
        bar.SetSize(Vector2(6.0, 100.0));
        bar.Reparent(tile);

        // Up to two lines, clipped with an ellipsis on the second.
        let label = CCUI_MakeText(CCUI_Ellipsize(CCUI_EntryLabel(info, index), 46), 30, n"Semi-Bold", CCUI_Red());
        label.SetName(n"label");
        label.SetAnchor(inkEAnchor.TopLeft);
        label.SetMargin(inkMargin(20.0, 10.0, 0.0, 0.0));
        label.SetFitToContent(false);
        label.SetSize(Vector2(labelW, 72.0));
        label.SetWrapping(true, labelW);
        label.SetOverflowPolicy(textOverflowPolicy.DotsEndLastLine);
        label.Reparent(tile);

        // Index + internal name help tell apart modded entries that share a display name.
        let internal = NameToString(CCUI_EntryName(info, index));
        let sub = CCUI_MakeText(CCUI_Ellipsize(s"#\(index)  \(internal)", 36), 22, n"Regular", CCUI_MildRed());
        sub.SetName(n"sub");
        sub.SetAnchor(inkEAnchor.BottomLeft);
        sub.SetAnchorPoint(Vector2(0.0, 1.0));
        sub.SetMargin(inkMargin(20.0, 0.0, 0.0, 8.0));
        sub.SetFitToContent(false);
        sub.SetSize(Vector2(textW, 28.0));
        sub.SetOverflowPolicy(textOverflowPolicy.DotsEnd);
        sub.Reparent(tile);

        // Gold star, shown only on favorites; clicking it unfavorites without applying (see OnTileRelease).
        let star = new inkImage();
        star.SetName(n"star");
        star.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\atlas_nameplate.inkatlas");
        star.SetTexturePart(n"icon_star");
        star.SetAnchor(inkEAnchor.TopRight);
        star.SetAnchorPoint(Vector2(1.0, 0.0));
        star.SetMargin(inkMargin(0.0, 10.0, 10.0, 0.0));
        star.SetSize(Vector2(38.0, 38.0));
        star.SetInteractive(true);
        star.RegisterToCallback(n"OnRelease", this, n"OnStarRelease");
        star.RegisterToCallback(n"OnHoverOver", this, n"OnStarHoverOver");
        star.RegisterToCallback(n"OnHoverOut", this, n"OnStarHoverOut");
        star.Reparent(tile);

        tile.RegisterToCallback(n"OnRelease", this, n"OnTileRelease");
        tile.RegisterToCallback(n"OnHoverOver", this, n"OnTileHoverOver");
        tile.RegisterToCallback(n"OnHoverOut", this, n"OnTileHoverOut");

        return tile;
    }

    // Vanilla option-row look: dark red fill, red frame and text; the active value is cyan.
    private func RestyleTiles() {
        let current = this.GetCurrent();
        for tile in this.m_tiles {
            let index = CCUI_TileIndex(tile);
            let selected = index == current;
            let hovered = index == this.m_hovered;

            let bg = tile.GetWidget(n"bg");
            let frame = tile.GetWidget(n"frame");
            let bar = tile.GetWidget(n"bar");
            let label = tile.GetWidget(n"label");
            let sub = tile.GetWidget(n"sub");
            // Only favorites show a star (clicking it unfavorites); others get the full width for the name.
            let star = tile.GetWidget(n"star");
            let fav = this.IsFavorite(index);
            star.SetVisible(fav);
            star.SetInteractive(fav);
            if fav {
                star.SetTintColor(CCUI_Gold());
                star.SetOpacity(1.0);
            }
            let labelW = this.m_tileW - (fav ? 84.0 : 40.0);
            label.SetSize(Vector2(labelW, 72.0));
            (label as inkText).SetWrapping(true, labelW);

            if selected {
                bg.SetTintColor(CCUI_FaintBlue());
                bg.SetOpacity(0.9);
                CCUI_SetTint(frame, CCUI_Blue());
                frame.SetOpacity(1.0);
                bar.SetTintColor(CCUI_Blue());
                bar.SetOpacity(1.0);
                label.SetTintColor(CCUI_Blue());
                sub.SetTintColor(CCUI_MildBlue());
                // The pad's focus on the applied entry: a brighter frame.
                if hovered && this.m_padActive {
                    CCUI_SetTint(frame, CCUI_ActiveRed());
                }
            } else if hovered {
                bg.SetTintColor(CCUI_HoverRed());
                bg.SetOpacity(0.9);
                CCUI_SetTint(frame, CCUI_Red());
                frame.SetOpacity(1.0);
                bar.SetTintColor(CCUI_Red());
                bar.SetOpacity(1.0);
                label.SetTintColor(CCUI_ActiveRed());
                sub.SetTintColor(CCUI_Red());
            } else {
                bg.SetTintColor(CCUI_DarkRed());
                bg.SetOpacity(0.55);
                CCUI_SetTint(frame, CCUI_MildRed());
                frame.SetOpacity(0.7);
                bar.SetTintColor(CCUI_MildRed());
                bar.SetOpacity(0.6);
                label.SetTintColor(CCUI_Red());
                sub.SetTintColor(CCUI_MildRed());
            }
        }
    }

    private func ShowToast(added: Bool, name: String) {
        let color = added ? CCUI_Gold() : CCUI_MildRed();
        this.m_toastIcon.SetTintColor(color);
        this.m_toastIcon.SetOpacity(added ? 1.0 : 0.5);
        this.m_toastText.SetTintColor(color);
        this.m_toastText.SetText(CCUI_Ellipsize((added ? "Added to favorites: " : "Removed from favorites: ") + name, 52));

        // Restart: visible now, hold, then fade out.
        this.m_toast.StopAllAnimations();
        this.m_toast.SetOpacity(1.0);
        let fade = new inkAnimTransparency();
        fade.SetStartTransparency(1.0);
        fade.SetEndTransparency(0.0);
        fade.SetStartDelay(1.8);
        fade.SetDuration(0.6);
        let anim = new inkAnimDef();
        anim.AddInterpolator(fade);
        this.m_toast.PlayAnimation(anim);
    }

    private func UpdateInfo() {
        let favs = OptionFavorites.Get();
        let info = this.GetInfo();
        let favCount = IsDefined(favs) && IsDefined(info) ? favs.CountFor(CCUI_RowKeyOf(info)) : 0;
        // With a search: "matches of total".
        let count = StrLen(this.m_search) > 0 ? s"\(ArraySize(this.m_slots)) of \(this.GetCount())" : s"\(this.GetCount())";
        this.m_info.SetText(s"\(count) options  ·  \(favCount) fav  ·  page \(this.m_page + 1)/\(this.PageCount())  ·  current #\(this.GetCurrent())");
        this.m_clearBtn.SetVisible(StrLen(this.m_search) > 0);
        this.UpdatePager();
        this.UpdateFavButton();
    }

    // The page number buttons: the current page cyan, like the applied entry; a "..." for pages
    // left out. Rebuilt only when the page or the number of pages changed.
    private func UpdatePager() {
        let count = this.PageCount();
        if count == this.m_pagerCount && this.m_page == this.m_pagerPage {
            return;
        }
        this.m_pagerCount = count;
        this.m_pagerPage = this.m_page;
        // A removed button under the pointer gets no hover-out; one still there hovers again.
        this.m_pointerOnButton = false;
        this.m_pageNumbers.RemoveAllChildren();
        for page in CCUI_PageSlots(count, this.m_page) {
            if page < 0 {
                let gap = CCUI_MakeText("...", 34, n"Semi-Bold", CCUI_MildRed());
                gap.SetVAlign(inkEVerticalAlign.Center);
                gap.SetMargin(inkMargin(4.0, 0.0, 16.0, 0.0));
                gap.Reparent(this.m_pageNumbers);
            } else {
                let btn = this.MakeButton(StringToName(s"ccui_page_\(page)"), s"\(page + 1)", n"OnPageNumberRelease", 64.0);
                btn.SetMargin(inkMargin(0.0, 0.0, 12.0, 0.0));
                btn.Reparent(this.m_pageNumbers);
            }
        }
    }

    private func UpdateFavButton() {
        let star = this.m_favBtn.GetWidget(n"favStar");
        let current = this.GetCurrent();
        if current < 0 {
            star.SetOpacity(0.2);
            return;
        }
        let fav = this.IsFavorite(current);
        star.SetTintColor(fav ? CCUI_Gold() : CCUI_MildRed());
        star.SetOpacity(fav ? 1.0 : 0.6);
    }

    // Shared by the tile stars, the footer star and the pad's Y.
    private func ToggleFavorite(index: Int32) {
        let info = this.GetInfo();
        let favs = OptionFavorites.Get();
        if index < 0 || !IsDefined(info) || !IsDefined(favs) {
            return;
        }
        let key = CCUI_FavoriteKey(info, index);
        let now = favs.Toggle(key);
        CCUI_Log(s"favorite \(NameToString(key)) -> \(now)");
        this.ShowToast(now, CCUI_EntryLabel(info, index));
        if IsDefined(this.m_menu) {
            this.m_menu.PlaySound(n"Button", n"OnPress");
        }
        // Re-sort but stay on the same page.
        this.BuildOrder();
        this.m_page = Min(this.m_page, this.PageCount() - 1);
        this.Rebuild();
    }

    private func MakeButton(name: CName, text: String, callback: CName, width: Float) -> ref<inkCanvas> {
        let btn = new inkCanvas();
        btn.SetName(name);
        btn.SetSize(Vector2(width, 76.0));
        btn.SetMargin(inkMargin(0.0, 0.0, 20.0, 0.0));
        btn.SetInteractive(true);

        let bg = new inkRectangle();
        bg.SetName(n"bg");
        bg.SetAnchor(inkEAnchor.Fill);
        bg.Reparent(btn);

        let frame = CCUI_AddFrame(btn, CCUI_Red(), 2.0, 0.8);
        frame.SetName(n"frame");

        let label = CCUI_MakeText(text, 34, n"Semi-Bold", CCUI_Red());
        label.SetName(n"label");
        label.SetAnchor(inkEAnchor.Centered);
        label.SetAnchorPoint(Vector2(0.5, 0.5));
        label.Reparent(btn);

        btn.RegisterToCallback(n"OnRelease", this, callback);
        btn.RegisterToCallback(n"OnHoverOver", this, n"OnButtonHoverOver");
        btn.RegisterToCallback(n"OnHoverOut", this, n"OnButtonHoverOut");
        this.StyleButton(btn, false);
        return btn;
    }

    // The current page's number is drawn cyan, like the applied entry.
    private func StyleButton(btn: wref<inkCanvas>, hovered: Bool) {
        if !IsDefined(btn) {
            return;
        }
        let active = CCUI_IndexFromName(btn, "ccui_page_") == this.m_page;
        let bg = btn.GetWidget(n"bg");
        let frame = btn.GetWidget(n"frame");
        let label = btn.GetWidget(n"label");
        if active {
            bg.SetTintColor(CCUI_FaintBlue());
            bg.SetOpacity(0.9);
            CCUI_SetTint(frame, CCUI_Blue());
            frame.SetOpacity(1.0);
            label.SetTintColor(CCUI_Blue());
        } else {
            bg.SetTintColor(hovered ? CCUI_HoverRed() : CCUI_DarkRed());
            bg.SetOpacity(0.8);
            CCUI_SetTint(frame, CCUI_Red());
            frame.SetOpacity(hovered ? 1.0 : 0.8);
            label.SetTintColor(hovered ? CCUI_ActiveRed() : CCUI_Red());
        }
    }

    // Wraps around at either end.
    private func ChangePage(page: Int32) {
        let count = this.PageCount();
        let wrapped = page < 0 ? count - 1 : (page >= count ? 0 : page);
        if wrapped != this.m_page {
            this.m_page = wrapped;
            if !this.m_padActive {
                this.m_hovered = -1;
            }
            this.Rebuild();
        }
    }

    // ---- controller ----
    // The pad moves a focus over the tiles (drawn as hovered): D-pad moves (left / right in
    // reading order, past the first or last tile or row to the previous or next page), A applies,
    // LB / RB page, Y favorites. B closes through the menu's own "back" (MenuHooks.reds). The
    // first D-pad press only shows the focus, on the applied entry. While the focus is shown, a
    // pointer click on a tile is ignored (A applies the focus instead, and the pointer's hover
    // moves the focus); a mouse press ends it.

    public func IsPadActive() -> Bool = this.m_padActive

    public func PadStart() {
        if this.m_padActive || !this.IsOpen() || this.IsSearchFocused() {
            return;
        }
        this.m_padActive = true;
        this.PadFocusCurrent();
    }

    public func PadStop() {
        if !this.m_padActive {
            return;
        }
        this.m_padActive = false;
        this.m_hovered = -1;
        this.m_padHint.SetVisible(false);
        this.RestyleTiles();
    }

    // The focus on the entry applied now if it's on the page, else the first tile.
    private func PadFocusCurrent() {
        this.m_padIndex = 0;
        let current = this.GetCurrent();
        let i = 0;
        while i < ArraySize(this.m_tiles) {
            if CCUI_TileIndex(this.m_tiles[i]) == current {
                this.m_padIndex = i;
            }
            i += 1;
        }
        this.PadApply();
        this.RestyleTiles();
    }

    // Shows the focus (after a move or a rebuild), clamped to the tiles there are.
    private func PadApply() {
        if !this.m_padActive {
            return;
        }
        this.m_hovered = -1;
        if ArraySize(this.m_tiles) > 0 {
            this.m_padIndex = Clamp(this.m_padIndex, 0, ArraySize(this.m_tiles) - 1);
            this.m_hovered = CCUI_TileIndex(this.m_tiles[this.m_padIndex]);
        }
        this.m_padHint.SetText("A apply  ·  B close  ·  LB/RB page  ·  Y fav");
        this.m_padHint.SetVisible(true);
    }

    // A controller button (CCUI_Pad* in PadNav.reds) while the grid is open.
    public func PadHandle(button: Int32) {
        if this.IsSearchFocused() {
            return;
        }
        if button == CCUI_PadPrior() {
            this.PadTurnPage(-1);
        } else if button == CCUI_PadNext() {
            this.PadTurnPage(1);
        } else if button == CCUI_PadMark() {
            // Y on the focus, or on the tile under the pointer.
            if this.m_hovered >= 0 {
                this.ToggleFavorite(this.m_hovered);
            }
        } else if button == CCUI_PadSelect() {
            if this.m_padActive && !this.m_pointerOnButton && this.m_hovered >= 0 && IsDefined(this.m_menu) {
                this.m_menu.CCUI_Apply(this.m_hovered);
            }
        } else if !this.m_padActive {
            this.PadStart();
        } else if button == CCUI_PadUp() {
            this.PadMove(0, -1);
        } else if button == CCUI_PadDown() {
            this.PadMove(0, 1);
        } else if button == CCUI_PadLeft() {
            this.PadMove(-1, 0);
        } else if button == CCUI_PadRight() {
            this.PadMove(1, 0);
        }
    }

    public func PadMove(dx: Int32, dy: Int32) {
        let cols = this.m_cols;
        let count = ArraySize(this.m_tiles);
        if count == 0 {
            return;
        }
        let idx = Clamp(this.m_padIndex, 0, count - 1);
        let row = idx / cols;
        let col = idx % cols;
        let lastRow = (count - 1) / cols;
        let pages = this.PageCount();
        // Left / right in reading order: past the page's first or last tile to the previous or
        // next page's last or first tile.
        if dx < 0 {
            if idx > 0 {
                idx -= 1;
            } else if pages > 1 {
                this.PadTurnPage(-1);
                idx = ArraySize(this.m_tiles) - 1;
            }
        } else if dx > 0 {
            if idx + 1 < count {
                idx += 1;
            } else if pages > 1 {
                this.PadTurnPage(1);
                idx = 0;
            }
        } else if dy < 0 {
            if row > 0 {
                idx -= cols;
            } else if pages > 1 {
                this.PadTurnPage(-1);
                idx = ((ArraySize(this.m_tiles) - 1) / cols) * cols + col;
            }
        } else if dy > 0 {
            if row < lastRow {
                idx = Min(idx + cols, count - 1);
            } else if pages > 1 {
                this.PadTurnPage(1);
                idx = col;
            }
        }
        this.m_padIndex = idx;
        this.PadApply();
        this.RestyleTiles();
    }

    // LB/RB, or moving past an edge.
    public func PadTurnPage(delta: Int32) {
        this.ChangePage(this.m_page + delta);
    }

    // ---- callbacks ----
    // A widget under the pointer gets every key's release before the menu does. Those here keep
    // them from the option list and the menu, except "back" (Esc, B, right click): the menu
    // closes the grid or leaves the search box with it, wherever the pointer is.

    protected cb func OnTileRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if Equals(e.GetTarget().GetName(), n"star") {
            return false;
        }
        // With the pad's focus shown, A applies the focus (PadHandle); the pointer's tile doesn't.
        if e.IsAction(n"click") && !this.m_padActive {
            let index = CCUI_TileIndex(e.GetCurrentTarget());
            CCUI_Log(s"click tile #\(index)");
            if index >= 0 && IsDefined(this.m_menu) {
                this.m_menu.CCUI_Apply(index);
            }
        }
        e.Handle();
        return true;
    }

    protected cb func OnStarRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") && !this.m_padActive {
            this.ToggleFavorite(CCUI_TileIndex(e.GetCurrentTarget().GetParentWidget()));
        }
        e.Handle();
        return true;
    }

    protected cb func OnFavCurrentRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            this.ToggleFavorite(this.GetCurrent());
        }
        e.Handle();
        return true;
    }

    // Only favorites have a visible star; dim it on hover to hint that a click removes it.
    protected cb func OnStarHoverOver(e: ref<inkPointerEvent>) -> Bool {
        e.GetCurrentTarget().SetOpacity(0.6);
        return false;
    }

    protected cb func OnStarHoverOut(e: ref<inkPointerEvent>) -> Bool {
        this.RestyleTiles();
        return false;
    }

    // While the pad's focus is shown, the pointer (e.g. the stick's cursor) moves it; A then
    // applies the tile under it.
    protected cb func OnTileHoverOver(e: ref<inkPointerEvent>) -> Bool {
        if this.m_padActive {
            let pos = ArrayFindFirst(this.m_tiles, e.GetCurrentTarget() as inkCanvas);
            if pos >= 0 {
                this.m_padIndex = pos;
                this.PadApply();
            }
        } else {
            this.m_hovered = CCUI_TileIndex(e.GetCurrentTarget());
        }
        this.RestyleTiles();
        return false;
    }

    protected cb func OnTileHoverOut(e: ref<inkPointerEvent>) -> Bool {
        if !this.m_padActive && this.m_hovered == CCUI_TileIndex(e.GetCurrentTarget()) {
            this.m_hovered = -1;
            this.RestyleTiles();
        }
        return false;
    }

    protected cb func OnButtonHoverOver(e: ref<inkPointerEvent>) -> Bool {
        this.m_pointerOnButton = true;
        this.StyleButton(e.GetCurrentTarget() as inkCanvas, true);
        return false;
    }

    protected cb func OnButtonHoverOut(e: ref<inkPointerEvent>) -> Bool {
        this.m_pointerOnButton = false;
        this.StyleButton(e.GetCurrentTarget() as inkCanvas, false);
        return false;
    }

    // Mouse wheel pages the grid: up is the previous page.
    protected cb func OnPanelAxis(e: ref<inkPointerEvent>) -> Bool {
        if e.IsAction(n"mouse_wheel") {
            let axis = e.GetAxisData();
            if axis > 0.0 {
                this.ChangePage(this.m_page - 1);
            } else if axis < 0.0 {
                this.ChangePage(this.m_page + 1);
            }
            e.Handle();
            return true;
        }
        return false;
    }

    protected cb func OnPrevRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            this.ChangePage(this.m_page - 1);
        }
        e.Handle();
        return true;
    }

    protected cb func OnNextRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            this.ChangePage(this.m_page + 1);
        }
        e.Handle();
        return true;
    }

    protected cb func OnPageNumberRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            let page = CCUI_IndexFromName(e.GetCurrentTarget(), "ccui_page_");
            if page >= 0 {
                this.ChangePage(page);
            }
        }
        e.Handle();
        return true;
    }

    protected cb func OnCloseRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") && IsDefined(this.m_menu) {
            this.m_menu.CCUI_Close();
        }
        e.Handle();
        return true;
    }

    protected cb func OnBackdropRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        e.Handle();
        return true;
    }

    // A click on the box gives it focus.
    protected cb func OnSearchBoxRelease(e: ref<inkPointerEvent>) -> Bool {
        if e.IsAction(n"click") {
            this.FocusSearch();
            e.Handle();
            return true;
        }
        return false;
    }

    // Typed text changed: filter as you type.
    protected cb func OnSearchInput(widget: wref<inkWidget>) -> Bool {
        if this.m_settingSearchText || !IsDefined(this.m_searchInput) {
            return false;
        }
        let text = this.m_searchInput.GetText();
        if NotEquals(StrLower(CCUI_Trim(text)), this.m_search) {
            this.SetSearch(text);
        }
        return true;
    }

    // Enter leaves the box (the filter stays). Esc isn't handled here: its "back" does it in
    // SwallowWhileTyping. One Esc press also sends other actions (UI_Cancel, cancel, ...), and
    // leaving on the raw key let the first of them end the typing state, so the "back" after it
    // closed the grid too (up to 1.1.1).
    protected cb func OnSearchKey(event: ref<inkKeyInputEvent>) -> Bool {
        if Equals(event.GetAction(), EInputAction.IACT_Release) {
            let key = event.GetKey();
            if Equals(key, EInputKey.IK_Enter) {
                this.BlurSearch();
                this.m_typing = false;
            }
        }
        return false;
    }

    protected cb func OnClearSearchRelease(e: ref<inkPointerEvent>) -> Bool {
        if CCUI_IsBack(e) {
            return false;
        }
        if e.IsAction(n"click") {
            this.SetSearchText("");
            this.SetSearch("");
        }
        e.Handle();
        return true;
    }
}

// ---- helpers ----

// Esc, the pad's B or a right click.
public func CCUI_IsBack(e: ref<inkPointerEvent>) -> Bool {
    return e.IsAction(n"back");
}

// Tiles are named "grid_tile_<index>".
public func CCUI_TileIndex(widget: wref<inkWidget>) -> Int32 {
    return CCUI_IndexFromName(widget, "grid_tile_");
}

// The search matches the entry's display name or its internal name, case-insensitive.
public func CCUI_MatchesSearch(info: ref<gameuiCharacterCustomizationInfo>, index: Int32, search: String) -> Bool {
    return StrFindFirst(StrLower(CCUI_EntryLabel(info, index)), search) >= 0
        || StrFindFirst(StrLower(NameToString(CCUI_EntryName(info, index))), search) >= 0;
}

public func CCUI_Trim(text: String) -> String {
    let start = 0;
    let end = StrLen(text);
    while start < end && Equals(StrMid(text, start, 1), " ") {
        start += 1;
    }
    while end > start && Equals(StrMid(text, end - 1, 1), " ") {
        end -= 1;
    }
    return StrMid(text, start, end - start);
}

// Whether the search box takes the focus back after losing it: only while the player is still
// in it (keep) and the grid is open.
public func CCUI_KeepsSearchFocus(keep: Bool, open: Bool) -> Bool {
    return keep && open;
}
