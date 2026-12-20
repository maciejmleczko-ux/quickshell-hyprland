import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"
import "hue.js" as Hue
import "carousel.js" as CM

// Appearance panel ("Wygląd") with two tabs:
//   Motywy – colour themes (palette + paired wallpaper) and "Z tapety" (colours from the
//            wallpaper) in a glass panel that drops out of the Dynamic Island;
//   Tapety – full screen: a toolbar and a carousel of sheared wallpaper cards float over a
//            live, dimmed preview of the focused wallpaper (WallpaperCarousel.qml). The old
//            grid (with the crop frame for portrait / ultrawide monitors) is one key away.
// Open/close via ShellState.wallpaperPickerOpen / ShellState.toggleAppearance(tab)
// (qs -c hyprshell ipc call theme togglePicker | wallpaper togglePicker).
//
// Keys (both tabs): 1 / 2 or Ctrl+Tab – switch tab, / or Ctrl+F – search, Esc – clear the
// search / close, Enter – apply and close.
//   Motywy: arrows/Tab – move, Shift+Enter – colours only (keep the wallpaper).
//   Tapety: ←/→ (wheel, drag/flick) – move, Home/End, PgUp/PgDn – ±5, Space – apply and stay,
//           R – random (of the shown ones), G – grid ⇄ carousel, H – recently used,
//           P – slideshow on/off, [ / ] – colour filter, C – clear filters.
// Mouse: click on a side card – focus it, click on the focused card – apply and close.
//
// Motion of the Tapety stage (all interruptible; Theme.reduceMotion → ≤ 150 ms cross-fades):
//   open   – the backdrop (live preview) settles from 1.05 while the scrim dims it, the
//            toolbar drops out of the island (GlassPanel), the cards fan out of a stack behind
//            the focused one with a stagger by distance (WallpaperCarousel / carousel.js), the
//            caption and key hints rise last (Reveal + lateProgress);
//   close  – the same path backwards in ~60 % of the time; re-opening mid-way turns around;
//   apply  – (Enter / click on the focused card) the card morphs into the full screen –
//            growing, de-shearing, losing its corner radius – while the rest of the stage
//            folds away and the desktop's own transition (Background.qml, Settings
//            .wallpaperTransition, "wipe" starts at the card) runs underneath; the morph then
//            fades and hands over to the real wallpaper.
Scope {
    id: root

    // Referencing ThemeService here creates it at startup: it restores the saved palette,
    // syncs Hyprland borders and registers the "theme" IPC target.
    readonly property bool themeServiceReady: ThemeService.ready

    // Remembered while the shell runs (the window itself is freed when closed).
    property bool gridMode: false
    property bool recentOnly: false
    property string hueFilter: ""          // bucket id (hue.js), "" = all colours

    readonly property var slideshowSteps: [5, 10, 15, 30, 60, 120, 240]

    function close(): void { ShellState.wallpaperPickerOpen = false }

    // The apply morph is running: the window stays a little longer before it is unloaded.
    property bool applying: false

    function cycleHue(step: int): void {
        const ids = Hue.BUCKETS.map(b => b.id);
        const i = ids.indexOf(root.hueFilter);
        const n = ids.length + 1;               // + "all"
        const next = ((i < 0 ? n - 1 : i) + step + n) % n;
        root.setHue(next === n - 1 ? "" : ids[next]);
    }

    function setHue(id: string): void {
        root.hueFilter = id;
        if (id !== "") Wallpaper.ensureColors();
    }

    function stepSlideshowInterval(step: int): void {
        const s = root.slideshowSteps;
        let i = s.findIndex(v => v >= Wallpaper.slideshowInterval);
        if (i < 0) i = s.length - 1;
        Wallpaper.setSlideshowInterval(s[Math.max(0, Math.min(s.length - 1, i + step))]);
    }

    function intervalLabel(min: int): string {
        return min % 60 === 0 ? (min / 60) + "h" : min + "m";
    }

    // Keeps the window alive while the exit animation plays (common/Presence.qml).
    Presence {
        id: presence
        open: ShellState.wallpaperPickerOpen
        // Exit of the stage (Reveal closeMs 264 ms) or the apply morph (≈ 560 ms).
        interval: root.applying ? 700 : Math.max(Theme.exitMs, 320)
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            // The monitor that had focus when the panel opened (ShellState.overlayScreen):
            // the panel is sized for it and the previews are cropped like on it.
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-appearance"
            WlrLayershell.layer: WlrLayer.Overlay
            // While closing: no keyboard grab, clicks go through.
            WlrLayershell.keyboardFocus: win.presented ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.presented ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            // Open and past the first frame (drives the enter / exit animation).
            readonly property bool presented: win.ready && ShellState.wallpaperPickerOpen
            onPresentedChanged: {
                if (!win.presented) return;
                // Re-opened during the apply morph: drop it, the stage turns around.
                if (root.applying) morph.cancel();
                win.focusMain();
            }

            // Card geometry of the grids: thumbnails get `thumbRadius`, the selection pill
            // around a card (inset by Theme.gap) is concentric with it.
            readonly property int thumbRadius: Theme.px(10)
            readonly property int cellRadius: win.thumbRadius + Theme.gap
            // Active ring: 3 px gap + 2 px ring outside the thumbnail.
            readonly property int ringGap: 3
            readonly property int ringWidth: 2

            // This monitor's aspect ratio (logical size, rotation included): portrait < 1.
            readonly property real screenAspect: win.width > 0 && win.height > 0 ? win.width / win.height : 16 / 9
            readonly property bool portrait: win.screenAspect < 1
            readonly property real dpr: win.devicePixelRatio > 0 ? win.devicePixelRatio : (win.screen?.devicePixelRatio ?? 1)
            // Narrow panel: compact header and footer.
            readonly property bool compact: panel.width < Theme.px(760)
            readonly property bool narrow: win.width < Theme.px(980)

            // 0 = Motywy, 1 = Tapety
            readonly property int tab: ShellState.appearanceTab === 0 ? 0 : 1

            readonly property string q: search.text.trim().toLowerCase()
            readonly property string wq: wallSearch.text.trim().toLowerCase()

            // ---- Tapety: folder (or recently used) → colour filter → search
            readonly property var shown: {
                let list;
                if (root.recentOnly) {
                    const inDir = new Set(Array.from(Wallpaper.files));
                    list = Wallpaper.recent.filter(p => inDir.has(p) || p === Wallpaper.current);
                } else {
                    list = Array.from(Wallpaper.files);
                }
                if (root.hueFilter !== "") {
                    const rev = Wallpaper.hueRevision; // re-filter as results come in
                    list = list.filter(p => Wallpaper.hueOf(p) === root.hueFilter);
                }
                if (win.wq !== "") list = list.filter(p => Wallpaper.fileName(p).toLowerCase().includes(win.wq));
                return list;
            }
            property int wallIndex: -1
            readonly property string selected: win.wallIndex >= 0 && win.wallIndex < win.shown.length
                ? win.shown[win.wallIndex] : ""
            property string _lastSelected: ""
            onSelectedChanged: {
                if (win.selected !== "") win._lastSelected = win.selected;
                previewDelay.restart();
            }
            onWallIndexChanged: if (grid.currentIndex !== win.wallIndex) grid.currentIndex = win.wallIndex

            // ---- Motywy: "Z tapety" card first, then the presets
            readonly property var themeModel: {
                const autoCard = { auto: true, id: "wallpaper", name: "Z tapety" };
                const all = [autoCard].concat(ThemeService.themes);
                if (win.q === "") return all;
                return all.filter(t => t.name.toLowerCase().includes(win.q) || t.id.toLowerCase().includes(win.q)
                    || (t.auto && "auto wallpaper tapeta".includes(win.q)));
            }
            readonly property var selectedTheme: themeGrid.currentIndex >= 0 && themeGrid.currentIndex < win.themeModel.length
                ? win.themeModel[themeGrid.currentIndex] : null

            function themeWallpaper(t: var): string {
                if (!t) return "";
                return t.auto ? Wallpaper.current : ThemeService.wallpaperFor(t);
            }

            // Path under the mouse (grids) – otherwise the selection – previewed full screen.
            // In the carousel the preview follows the focused card after a short pause, so a
            // fast flick does not decode every wallpaper it passes.
            property string preview: ""
            property string stagePreview: ""
            Timer {
                id: previewDelay
                interval: Theme.reduceMotion ? 60 : 160
                onTriggered: win.stagePreview = win.selected
            }
            readonly property string previewPath: win.preview
                || (win.tab === 0 ? win.themeWallpaper(win.selectedTheme) : (win.stagePreview || win.selected))

            Component.onCompleted: {
                win.reselect("");
                win.stagePreview = win.selected;
                win.selectCurrentTheme();
                Wallpaper.rescan();
                Wallpaper.ensureColors();
                ThemeService.reload();
                win.focusMain();
                win.ready = true;
            }

            function setTab(t: int): void {
                ShellState.appearanceTab = t;
                win.preview = "";
            }
            onTabChanged: win.focusMain()

            function focusMain(): void {
                if (win.tab === 0) themeGrid.forceActiveFocus();
                else if (root.gridMode) grid.forceActiveFocus();
                else carousel.forceActiveFocus();
            }

            function toggleGrid(): void {
                root.gridMode = !root.gridMode;
                win.preview = "";
                if (root.gridMode && win.wallIndex >= 0) grid.positionViewAtIndex(win.wallIndex, GridView.Center);
                else carousel.snap(Math.max(0, win.wallIndex));
                win.focusMain();
            }

            // Keep the selected wallpaper when the list changes (filter, search, rescan);
            // else the one on the desktop, else the first.
            function reselect(keep: string): void {
                let i = keep !== "" ? win.shown.indexOf(keep) : -1;
                if (i < 0) i = win.shown.indexOf(Wallpaper.current);
                if (i < 0) i = win.shown.length > 0 ? 0 : -1;
                const moved = i !== win.wallIndex;
                win.wallIndex = i;
                grid.currentIndex = i;
                if (i >= 0) grid.positionViewAtIndex(i, GridView.Center);
                // Deferred: carousel.model (a binding to `shown`) may not be updated yet.
                if (moved || carousel.target !== Math.max(0, i)) Qt.callLater(() => carousel.snap(Math.max(0, win.wallIndex)));
            }
            onShownChanged: win.reselect(win._lastSelected)

            function selectWall(i: int): void {
                if (win.shown.length === 0) return;
                win.wallIndex = Math.max(0, Math.min(win.shown.length - 1, i));
                if (root.gridMode) grid.positionViewAtIndex(win.wallIndex, GridView.Contain);
            }

            function selectCurrentTheme(): void {
                const id = ThemeService.mode === "wallpaper" ? "wallpaper" : ThemeService.current;
                const i = win.themeModel.findIndex(t => t.id === id);
                themeGrid.currentIndex = i >= 0 ? i : (win.themeModel.length > 0 ? 0 : -1);
                if (i >= 0) themeGrid.positionViewAtIndex(i, GridView.Center);
            }
            onThemeModelChanged: win.selectCurrentTheme()

            function apply(path: string, closeAfter: bool): void {
                if (path !== "") Wallpaper.set(path);
                if (closeAfter) root.close();
            }

            // Apply and close with the morph: the focused card grows into the screen. Falls
            // back to apply() where there is no card to grow (grid, reduced motion, no delegate).
            function applyAnimated(path: string): void {
                if (path === "") return;
                const r = Theme.reduceMotion || root.gridMode || win.tab !== 1 || path !== win.selected
                    ? null : carousel.cardRect(win.wallIndex);
                if (!r) { win.apply(path, true); return; }
                const from = { x: carousel.x + r.x, y: carousel.y + r.y, w: r.w, h: r.h, skew: r.skew, radius: r.radius };
                morph.start(path, from);
                carousel.hiddenIndex = win.wallIndex;
                root.applying = true;
                Wallpaper.setFrom(path, win.screen?.name ?? "",
                                  (from.x + from.w / 2) / Math.max(1, win.width),
                                  (from.y + from.h / 2) / Math.max(1, win.height));
                root.close();
            }

            function applyTheme(t: var, withWallpaper: bool, closeAfter: bool): void {
                if (t) {
                    if (t.auto) ThemeService.fromWallpaper();
                    else ThemeService.apply(t.id, withWallpaper);
                }
                if (closeAfter) root.close();
            }

            // Random wallpaper among the shown ones (respects the colour filter / search).
            function randomize(): void {
                const pool = win.shown.filter(p => p !== Wallpaper.current);
                if (pool.length === 0) return;
                const p = pool[Math.floor(Math.random() * pool.length)];
                Wallpaper.set(p);
                win.selectWall(win.shown.indexOf(p));
            }

            function toggleSlideshow(): void { Wallpaper.toggleSlideshow(root.hueFilter) }

            readonly property TextInput activeSearch: win.tab === 0 ? search : wallSearch

            function handleKey(event): bool {
                const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                const s = win.activeSearch;
                const typing = s.activeFocus && !ctrl;
                const walls = win.tab === 1;
                const inCarousel = walls && !root.gridMode;
                const g = win.tab === 0 ? themeGrid : grid;
                switch (event.key) {
                case Qt.Key_Escape:
                    if (s.text !== "") { s.text = ""; win.focusMain(); }
                    else if (s.activeFocus) win.focusMain();
                    else root.close();
                    return true;
                case Qt.Key_1:
                case Qt.Key_2:
                    if (typing || ctrl) return false;
                    win.setTab(event.key === Qt.Key_1 ? 0 : 1);
                    return true;
                case Qt.Key_Left:
                case Qt.Key_Right: {
                    if (s.activeFocus && s.text !== "") return false;
                    const d = event.key === Qt.Key_Left ? -1 : 1;
                    if (inCarousel) win.selectWall(win.wallIndex + d);
                    else if (d < 0) g.moveCurrentIndexLeft();
                    else g.moveCurrentIndexRight();
                    return true;
                }
                case Qt.Key_Up:
                    if (!inCarousel) g.moveCurrentIndexUp();
                    return true;
                case Qt.Key_Down:
                    if (!inCarousel) g.moveCurrentIndexDown();
                    return true;
                case Qt.Key_Home:
                case Qt.Key_End:
                    if (typing) return false;
                    if (walls) win.selectWall(event.key === Qt.Key_Home ? 0 : win.shown.length - 1);
                    else if (g.count > 0) g.currentIndex = event.key === Qt.Key_Home ? 0 : g.count - 1;
                    return true;
                case Qt.Key_PageUp:
                case Qt.Key_PageDown: {
                    const step = (event.key === Qt.Key_PageUp ? -1 : 1) * (inCarousel ? 5 : Math.max(1, grid.columns * 3));
                    if (walls) win.selectWall(win.wallIndex + step);
                    return true;
                }
                case Qt.Key_Tab:
                    if (ctrl) { win.setTab(1 - win.tab); return true; }
                    if (walls) win.selectWall((win.wallIndex + 1) % Math.max(1, win.shown.length));
                    else if (g.count > 0) g.currentIndex = (g.currentIndex + 1) % g.count;
                    return true;
                case Qt.Key_Backtab:
                    if (ctrl) { win.setTab(1 - win.tab); return true; }
                    if (walls) win.selectWall((win.wallIndex - 1 + win.shown.length) % Math.max(1, win.shown.length));
                    else if (g.count > 0) g.currentIndex = (g.currentIndex - 1 + g.count) % g.count;
                    return true;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (win.tab === 0) win.applyTheme(win.selectedTheme, !shift, true);
                    else win.applyAnimated(win.selected);
                    return true;
                case Qt.Key_Space:
                    if (typing || !walls) return false;
                    win.apply(win.selected, false);
                    return true;
                case Qt.Key_F:
                    if (ctrl) { s.forceActiveFocus(); return true; }
                    return false;
                case Qt.Key_Slash:
                    if (!s.activeFocus) { s.forceActiveFocus(); return true; }
                    return false;
                }
                // Letter shortcuts of the Tapety tab (not while typing a search).
                if (!walls || typing || (event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) !== 0) return false;
                switch (event.key) {
                case Qt.Key_R: win.randomize(); return true;
                case Qt.Key_G: win.toggleGrid(); return true;
                case Qt.Key_H: root.recentOnly = !root.recentOnly; return true;
                case Qt.Key_P: win.toggleSlideshow(); return true;
                case Qt.Key_C: root.setHue(""); root.recentOnly = false; return true;
                case Qt.Key_BracketLeft: root.cycleHue(-1); return true;
                case Qt.Key_BracketRight: root.cycleHue(1); return true;
                }
                return false;
            }

            // Shared key handler: shortcuts first, then start typing anywhere to search.
            function gridKey(event): void {
                if (win.handleKey(event)) {
                    event.accepted = true;
                    return;
                }
                const mod = (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) !== 0;
                if (!mod && event.text.length === 1 && event.text.trim() !== "") {
                    const s = win.activeSearch;
                    s.forceActiveFocus();
                    s.insert(s.cursorPosition, event.text);
                    event.accepted = true;
                }
            }

            // ─────────────────────────────────────────────── live preview + dimming
            // Two images cross-fade, so the previous preview stays until the next one is decoded.
            Item {
                id: previewLayer
                anchors.fill: parent
                opacity: win.presented ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: win.presented ? Theme.animMs : Theme.fadeOutMs } }
                // The backdrop settles from slightly zoomed in as it fades in (and recedes the
                // same way on exit) – depth without a blur pass over the full screen.
                property real enterK: win.presented ? 1 : 0
                Behavior on enterK { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.001 } }
                scale: Theme.reduceMotion ? 1 : 1.05 - 0.05 * previewLayer.enterK

                property int front: 0
                // URLs as we set them (Image.source is a QUrl whose string form may differ).
                property string urlA: ""
                property string urlB: ""
                readonly property string wanted: Wallpaper.toUrl(win.previewPath)
                onWantedChanged: previewLayer.load()
                Component.onCompleted: previewLayer.load()

                function load(): void {
                    const w = previewLayer.wanted;
                    if (w === "" || w === (previewLayer.front === 0 ? previewLayer.urlA : previewLayer.urlB)) return;
                    const back = previewLayer.front === 0 ? prevB : prevA;
                    if (previewLayer.front === 0) previewLayer.urlB = w; else previewLayer.urlA = w;
                    back.source = w;
                    if (back.status === Image.Ready) previewLayer.flip();
                }
                function flip(): void { previewLayer.front = 1 - previewLayer.front }

                Image {
                    id: prevA
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize: Qt.size(Math.round(win.width * win.dpr / 2), Math.round(win.height * win.dpr / 2))
                    opacity: previewLayer.front === 0 && status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animMs * 1.6; easing.type: Easing.InOutQuad } }
                    onStatusChanged: if (status === Image.Ready && previewLayer.front === 1 && previewLayer.urlA === previewLayer.wanted) previewLayer.flip()
                }
                Image {
                    id: prevB
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize: prevA.sourceSize
                    opacity: previewLayer.front === 1 && status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animMs * 1.6; easing.type: Easing.InOutQuad } }
                    onStatusChanged: if (status === Image.Ready && previewLayer.front === 0 && previewLayer.urlB === previewLayer.wanted) previewLayer.flip()
                }
            }

            Scrim {
                shown: win.presented
                onDismissed: root.close()
            }

            // Tapety: darker at the top and bottom, so the toolbar and captions stay legible
            // on any wallpaper; the middle stays close to the real thing.
            Rectangle {
                anchors.fill: parent
                opacity: win.presented && win.tab === 1 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.45) }
                    GradientStop { position: 0.22; color: Qt.rgba(0, 0, 0, 0.12) }
                    GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.12) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.55) }
                }
            }

            // ─────────────────────────────────────────────── Motywy (glass panel)
            GlassPanel {
                id: panel
                motion: true
                shown: win.presented && win.tab === 0
                // Visible right away when shown (GlassPanel waits for the fade): focus needs it.
                visible: panel.shown || panel.opacity > 0.001
                // Grows out of / retreats into the island's bottom edge.
                originX: win.width / 2
                originY: Theme.barAtBottom ? panel.y : Theme.islandBottom
                // Relative to the monitor: ≤ 94 % of its width; portrait monitors get a taller panel.
                width: Math.round(Math.min(Theme.px(1040), win.width * 0.94, win.width - 24))
                // Just below the island, never past the bottom edge.
                y: Theme.overlayTop + Theme.gap + Theme.px(4)
                x: Math.round((win.width - width) / 2)
                height: Math.round(Math.min(win.portrait ? Theme.px(1100) : Theme.px(680), win.height * 0.86,
                                            win.height - y - Theme.px(24)))
                radius: Theme.radiusLarge

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent; enabled: panel.shown }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.panelPadding + Theme.px(4)
                    spacing: Theme.gap + Theme.px(4)

                    // Header: title + info, tabs, search field
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 1.5

                        Text {
                            text: "󰏘"
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeTitle + Theme.fontPx(4)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: "Wygląd"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeTitle
                                font.weight: Font.DemiBold
                                font.letterSpacing: Theme.tracking(Theme.fontSizeTitle)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: (ThemeService.mode === "wallpaper"
                                        ? "Kolory z tapety"
                                        : (ThemeService.currentTheme ? ThemeService.currentTheme.name : ThemeService.current))
                                      + "  ·  motywy: " + ThemeService.themes.length
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideMiddle
                            }
                        }

                        SegmentedTabs {
                            tab: win.tab
                            iconsOnly: panel.width < Theme.px(560)
                            onSelected: index => win.setTab(index)
                        }

                        Rectangle {
                            Layout.preferredWidth: win.compact ? Math.max(Theme.px(110), panel.width * 0.24) : Theme.px(240)
                            implicitHeight: Theme.px(34)
                            radius: height / 2
                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)
                            border.width: search.activeFocus ? 1 : 0
                            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.padding
                                anchors.rightMargin: Theme.padding
                                spacing: Theme.gap

                                Text {
                                    text: ""
                                    color: search.activeFocus ? Theme.accent : Theme.fgDim
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize
                                }

                                TextInput {
                                    id: search
                                    Layout.fillWidth: true
                                    color: Theme.fg
                                    selectionColor: Theme.accent
                                    selectedTextColor: Theme.bg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    clip: true

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: search.text === ""
                                        text: "Szukaj (/)"
                                        color: Theme.fgDim
                                        font: search.font
                                    }

                                    Keys.onPressed: event => { event.accepted = win.handleKey(event) }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: themeGrid
                            anchors.fill: parent
                            focus: win.tab === 0
                            clip: true
                            model: win.themeModel
                            currentIndex: -1
                            keyNavigationEnabled: false
                            boundsBehavior: Flickable.StopAtBounds
                            highlightFollowsCurrentItem: true
                            highlightMoveDuration: Theme.animMs

                            // ≥ 2 columns, ~250 px each; thumbnails stay 16:9.
                            readonly property int columns: Math.max(2, Math.floor(width / Theme.px(250)))
                            cellWidth: Math.floor(width / columns)
                            cellHeight: Math.round((cellWidth - Theme.gap * 2) * 9 / 16) + 58 + Theme.gap * 2

                            Keys.onPressed: event => win.gridKey(event)

                            // Selection pill, concentric with the thumbnail inside it.
                            highlight: Rectangle {
                                radius: win.cellRadius
                                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.75)
                            }

                            delegate: Item {
                                id: card
                                required property var modelData
                                required property int index
                                readonly property bool isAuto: card.modelData.auto === true
                                readonly property bool isActive: card.isAuto
                                    ? ThemeService.mode === "wallpaper"
                                    : ThemeService.mode === "preset" && ThemeService.current === card.modelData.id
                                readonly property bool isSelected: GridView.isCurrentItem
                                // Palette shown on the card (the auto card shows the wallpaper-derived one).
                                readonly property var pal: card.isAuto ? ThemeService.wallpaperPalette : card.modelData.colors
                                readonly property string wallpaper: win.themeWallpaper(card.modelData)
                                width: themeGrid.cellWidth
                                height: themeGrid.cellHeight

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.gap
                                    spacing: 6

                                    // Thumbnail + active ring (accent, 2 px, 3 px gap, outside the image).
                                    Item {
                                        id: themeBox
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        scale: cardHover.pressed ? Theme.pressScale : (cardHover.containsMouse ? 1.02 : 1)
                                        Behavior on scale { NumberAnimation { duration: Theme.pressMs * 1.5; easing.type: Easing.OutQuad } }

                                        Rectangle {
                                            anchors.fill: parent
                                            anchors.margins: -(win.ringGap + win.ringWidth)
                                            radius: win.thumbRadius + win.ringGap + win.ringWidth
                                            color: "transparent"
                                            border.width: win.ringWidth
                                            border.color: Theme.accent
                                            opacity: card.isActive ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                        }

                                        ClippingRectangle {
                                            id: themeFrame
                                            anchors.fill: parent
                                            radius: win.thumbRadius
                                            color: card.pal && card.pal.bg ? card.pal.bg : Theme.bgAlt
                                            border.width: 1
                                            border.color: Theme.glassEdge

                                            Image {
                                                id: themeThumb
                                                anchors.fill: parent
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: true
                                                smooth: true
                                                sourceSize: Qt.size(384, 216)
                                                source: Wallpaper.toUrl(card.wallpaper)
                                                opacity: status === Image.Ready ? 1 : 0
                                                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                            }

                                            // Mini "window" in the theme's colours on top of its wallpaper
                                            Rectangle {
                                                visible: !!card.pal
                                                anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                                                width: Math.min(parent.width * 0.55, 140)
                                                height: Math.min(parent.height * 0.5, 62)
                                                radius: 6
                                                color: card.pal ? card.pal.bg : "transparent"
                                                border.width: 1
                                                border.color: card.pal ? card.pal.accent : "transparent"

                                                Column {
                                                    anchors { fill: parent; margins: 8 }
                                                    spacing: 5
                                                    Rectangle { width: parent.width * 0.7; height: 5; radius: 2.5; color: card.pal ? card.pal.fg : "transparent" }
                                                    Rectangle { width: parent.width * 0.45; height: 5; radius: 2.5; color: card.pal ? card.pal.fgDim : "transparent" }
                                                    Rectangle {
                                                        width: parent.width * 0.4; height: 12; radius: 4
                                                        color: card.pal ? card.pal.accent : "transparent"
                                                    }
                                                }
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                visible: card.isAuto && !card.pal
                                                text: "󰸉  …"
                                                color: Theme.fgDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall
                                            }

                                            // Badge on the active theme
                                            Rectangle {
                                                visible: card.isActive
                                                anchors { top: parent.top; right: parent.right; margins: 6 }
                                                width: 22; height: 22; radius: 11
                                                color: Theme.accent
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰄬"
                                                    color: Theme.bg
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: Theme.fontSizeSmall
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: card.isAuto ? "󰸉" : (card.modelData.dark ? "󰖔" : "󰖨")
                                            color: card.isActive ? Theme.accent : Theme.fgDim
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontSizeSmall
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: card.modelData.name
                                            color: card.isActive ? Theme.accent : (card.isSelected ? Theme.fg : Theme.fgDim)
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                            font.weight: card.isActive || card.isSelected ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        // 5 swatches: bg, surface, fg, accent, accentAlt
                                        Row {
                                            spacing: 3
                                            Repeater {
                                                model: ["bg", "surface", "fg", "accent", "accentAlt"]
                                                delegate: Rectangle {
                                                    id: swatch
                                                    required property string modelData
                                                    width: 14; height: 14; radius: 7
                                                    color: card.pal && card.pal[swatch.modelData] ? card.pal[swatch.modelData] : Theme.surface
                                                    border.width: 1
                                                    border.color: Theme.surfaceHi
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: card.isAuto
                                            ? "kolory z bieżącej tapety"
                                            : (card.modelData.builtin ? "wbudowany" : "własny") + "  ·  "
                                              + (card.modelData.dark ? "ciemny" : "jasny")
                                        color: Theme.fgDim
                                        opacity: 0.8
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: cardHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.preview = card.wallpaper
                                    onExited: if (win.preview === card.wallpaper) win.preview = ""
                                    onClicked: mouse => {
                                        themeGrid.currentIndex = card.index;
                                        win.applyTheme(card.modelData, (mouse.modifiers & Qt.ShiftModifier) === 0, false);
                                    }
                                    onDoubleClicked: mouse => win.applyTheme(card.modelData,
                                        (mouse.modifiers & Qt.ShiftModifier) === 0, true)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: themeGrid.count === 0
                            text: "Brak motywów dla „" + search.text.trim() + "”"
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }

                    // Footer: key hints
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 2

                        Repeater {
                            // Narrow panel: only the first three hints.
                            model: [["↵", "zastosuj i zamknij"], ["⇧↵", "tylko kolory"], ["klik", "zastosuj"],
                                    ["1 2", "karty"], ["Esc", "zamknij"]].slice(0, win.compact ? 3 : 5)
                            delegate: KeyHint {
                                required property var modelData
                                keys: modelData[0]
                                label: modelData[1]
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: ThemeService.mode === "wallpaper" ? "tryb: z tapety" : "tryb: motyw"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: win.compact ? Theme.px(140) : Theme.px(280)
                        }
                    }
                }
            }

            // ─────────────────────────────────────────────── Tapety (full screen)
            Item {
                id: stage
                anchors.fill: parent
                readonly property bool shown: win.presented && win.tab === 1
                // Visible as soon as it is shown (focus needs it) and until every part has left.
                visible: stage.shown || stageReveal.value > 0 || carousel.reveal > 0
                    || toolbar.opacity > 0.001 || gridPanel.opacity > 0.001

                // One linear driver for the parts without their own motion (caption, hints,
                // empty state); the deck has its own (it also folds away for the grid).
                Reveal {
                    id: stageReveal
                    open: stage.shown
                    openMs: CM.ENTER.totalMs
                    closeMs: Math.round(CM.ENTER.totalMs * 0.6)
                }
                // Caption and key hints: in last, out first, rising 12 px.
                readonly property real lateCaption: CM.lateProgress(stageReveal.value, 0.45)
                readonly property real lateHints: CM.lateProgress(stageReveal.value, 0.6)

                readonly property int margin: Math.max(Theme.px(16), Math.round(win.width * 0.025))
                readonly property int contentTop: toolbar.y + toolbar.height + Theme.gap * 2
                readonly property int contentBottom: hints.y - Theme.gap * 2
                readonly property real availH: Math.max(Theme.px(160), stage.contentBottom - stage.contentTop - caption.height - Theme.gap * 2)
                // Height of the focused card: landscape ≈ a third of the width, portrait taller
                // than wide (fewer cards visible); always fits between toolbar and captions.
                readonly property real cardHeight: Math.round(Math.max(Theme.px(140), Math.min(
                    stage.availH / 1.14,
                    win.portrait ? win.width * 1.15 : win.width * 0.34,
                    win.portrait ? stage.availH * 0.9 : stage.availH * 0.86)))

                // ── Toolbar: tabs · filter chip · grid / recent / slideshow · colours · search
                GlassPanel {
                    id: toolbar
                    z: 10              // hover captions of the buttons overlap the cards
                    motion: true
                    shown: stage.shown
                    originX: win.width / 2
                    originY: Theme.barAtBottom ? toolbar.y : Theme.islandBottom
                    readonly property int pad: Theme.px(8)
                    readonly property real naturalW: tbTabs.implicitWidth + tbTools.implicitWidth
                        + tbSwatches.implicitWidth + tbSearch.implicitWidth + flow.spacing * 3
                    width: Math.round(Math.min(toolbar.naturalW + toolbar.pad * 2, win.width - stage.margin * 2))
                    height: Math.round(flow.implicitHeight + toolbar.pad * 2)
                    x: Math.round((win.width - width) / 2)
                    y: Theme.overlayTop + Theme.gap * 2
                    radius: Math.min(height / 2, Theme.radiusLarge)
                    fill: Theme.glassThick

                    MouseArea { anchors.fill: parent; enabled: stage.shown }

                    Flow {
                        id: flow
                        x: toolbar.pad
                        y: toolbar.pad
                        width: toolbar.width - toolbar.pad * 2
                        spacing: Theme.gap * 1.5

                        SegmentedTabs {
                            id: tbTabs
                            tab: win.tab
                            iconsOnly: win.narrow
                            onSelected: index => win.setTab(index)
                        }

                        Row {
                            id: tbTools
                            spacing: Theme.px(6)
                            height: tbTabs.implicitHeight

                            // Chip: what is shown (colour filter / recent), click = show all.
                            Rectangle {
                                id: chip
                                anchors.verticalCenter: parent.verticalCenter
                                readonly property var bucket: Hue.find(swatchRow.hovered || root.hueFilter)
                                readonly property bool filtered: root.hueFilter !== "" || root.recentOnly
                                readonly property string text: {
                                    if (swatchRow.hovered !== "") return chip.bucket.name;
                                    let t = root.recentOnly ? "Ostatnie" : "";
                                    if (root.hueFilter !== "") t = t === "" ? chip.bucket.name : t + " · " + chip.bucket.name;
                                    return t === "" ? "Wszystkie" : t;
                                }
                                width: chipRow.implicitWidth + Theme.px(22)
                                height: Theme.px(32)
                                radius: height / 2
                                color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, chipArea.containsMouse && chip.filtered ? 0.14 : 0.07)
                                border.width: 1
                                border.color: chip.bucket ? chip.bucket.color : Theme.glassEdge

                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: Theme.px(7)
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Theme.px(9); height: width; radius: width / 2
                                        color: chip.bucket ? chip.bucket.color : (root.recentOnly ? Theme.accentAlt : Theme.accent)
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.text
                                        color: Theme.fg
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.hueFilter !== "" && Wallpaper.hueAnalyzing
                                            ? "󰑓 " + Wallpaper.hueKnown + "/" + Wallpaper.hueTotal
                                            : String(win.shown.length)
                                        color: Theme.fgDim
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: chip.filtered && swatchRow.hovered === ""
                                        text: "󰅖"
                                        color: Theme.fgDim
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                }

                                MouseArea {
                                    id: chipArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: chip.filtered ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: { root.setHue(""); root.recentOnly = false; }
                                }
                            }

                            ToolbarButton {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: root.gridMode ? "󰕰" : "󱂬"
                                hint: (root.gridMode ? "karuzela" : "siatka") + "  G"
                                active: root.gridMode
                                onClicked: win.toggleGrid()
                            }
                            ToolbarButton {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "󰥔"
                                hint: "ostatnie  H"
                                active: root.recentOnly
                                onClicked: root.recentOnly = !root.recentOnly
                            }
                            ToolbarButton {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: Wallpaper.slideshow ? "󰏤" : "󰐊"
                                label: Wallpaper.slideshow ? root.intervalLabel(Wallpaper.slideshowInterval) : ""
                                hint: Wallpaper.slideshow
                                    ? "pokaz co " + root.intervalLabel(Wallpaper.slideshowInterval) + " · kółko zmienia  P"
                                    : "pokaz slajdów (co " + root.intervalLabel(Wallpaper.slideshowInterval) + ")  P"
                                active: Wallpaper.slideshow
                                onClicked: win.toggleSlideshow()
                                onWheelStep: step => root.stepSlideshowInterval(step)
                            }
                        }

                        // Colour swatches: filter by dominant colour; the active one again = all.
                        Row {
                            id: tbSwatches
                            spacing: Theme.px(4)
                            height: tbTabs.implicitHeight

                            Item {
                                id: swatchRow
                                property string hovered: ""
                                visible: false
                            }

                            Repeater {
                                model: Hue.BUCKETS
                                delegate: Item {
                                    id: sw
                                    required property var modelData
                                    readonly property bool active: root.hueFilter === sw.modelData.id
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.px(26)
                                    height: Theme.px(26)

                                    // Ring around the active swatch (2 px, 2 px gap).
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width
                                        height: width
                                        radius: width / 2
                                        color: "transparent"
                                        border.width: 2
                                        border.color: Theme.fg
                                        opacity: sw.active ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: sw.active ? parent.width - Theme.px(8) : parent.width - Theme.px(6)
                                        height: width
                                        radius: width / 2
                                        color: sw.modelData.color
                                        border.width: 1
                                        border.color: Qt.rgba(0, 0, 0, 0.25)
                                        scale: swArea.pressed ? 0.85 : (swArea.containsMouse ? 1.12 : 1)
                                        Behavior on scale { NumberAnimation { duration: Theme.pressMs * 1.5; easing.type: Easing.OutQuad } }
                                        Behavior on width { NumberAnimation { duration: Theme.animMs } }
                                    }
                                    MouseArea {
                                        id: swArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onContainsMouseChanged: {
                                            if (swArea.containsMouse) swatchRow.hovered = sw.modelData.id;
                                            else if (swatchRow.hovered === sw.modelData.id) swatchRow.hovered = "";
                                        }
                                        onClicked: root.setHue(sw.active ? "" : sw.modelData.id)
                                    }
                                }
                            }
                        }

                        // Search: a round button that opens into a field.
                        Rectangle {
                            id: tbSearch
                            readonly property bool open: wallSearch.activeFocus || wallSearch.text !== ""
                            implicitWidth: tbSearch.open ? Theme.px(220) : Theme.px(32)
                            width: implicitWidth
                            height: tbTabs.implicitHeight
                            radius: height / 2
                            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, searchArea.containsMouse && !tbSearch.open ? 0.12 : 0.07)
                            border.width: wallSearch.activeFocus ? 1 : 0
                            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6)
                            Behavior on implicitWidth { enabled: !Theme.reduceMotion; PanelSpring {} }
                            clip: true

                            Text {
                                id: searchIcon
                                x: tbSearch.open ? Theme.px(12) : (tbSearch.width - width) / 2
                                anchors.verticalCenter: parent.verticalCenter
                                text: ""
                                color: wallSearch.activeFocus ? Theme.accent : Theme.fg
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize
                            }

                            MouseArea {
                                id: searchArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.IBeamCursor
                                onClicked: wallSearch.forceActiveFocus()
                            }

                            TextInput {
                                id: wallSearch
                                anchors.left: searchIcon.right
                                anchors.leftMargin: Theme.px(8)
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.px(12)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: tbSearch.open
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall
                                clip: true

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: wallSearch.text === ""
                                    text: "szukaj…"
                                    color: Theme.fgDim
                                    font: wallSearch.font
                                }

                                Keys.onPressed: event => { event.accepted = win.handleKey(event) }
                            }
                        }
                    }
                }

                // ── Carousel
                WallpaperCarousel {
                    id: carousel
                    x: 0
                    width: win.width
                    y: Math.round(stage.contentTop + (stage.availH - carousel.cardHeight * 1.14) / 2)
                    height: implicitHeight
                    // Stays visible when empty: it holds the keyboard focus (Esc, shortcuts).
                    visible: !root.gridMode || carousel.reveal > 0
                    focus: win.tab === 1 && !root.gridMode
                    model: win.shown
                    currentIndex: Math.max(0, win.wallIndex)
                    cardHeight: stage.cardHeight
                    portrait: win.portrait
                    dpr: win.dpr
                    onIndexRequested: index => win.selectWall(index)
                    onActivated: index => win.applyAnimated(win.shown[index] ?? "")
                    Keys.onPressed: event => win.gridKey(event)
                    // Cards fan out on open, fold back on close and for the grid (G).
                    open: stage.shown && !root.gridMode
                }

                // Caption under the focused card: index, colour, state – on a dark pill so it
                // reads on bright wallpapers too.
                Item {
                id: captionGroup
                anchors.fill: parent
                opacity: stage.lateCaption
                visible: opacity > 0.001
                transform: Translate { y: Theme.reduceMotion ? 0 : (1 - stage.lateCaption) * Theme.px(12) }
                Rectangle {
                    visible: caption.visible
                    x: caption.x - Theme.px(14)
                    y: caption.y - Theme.px(4)
                    width: caption.width + Theme.px(28)
                    height: caption.height + Theme.px(8)
                    radius: height / 2
                    color: Qt.rgba(0, 0, 0, 0.38)
                }
                Row {
                    id: caption
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.gridMode ? stage.contentBottom - height
                                     : Math.round(carousel.y + carousel.cardHeight * (1 + 0.035) + Theme.gap * 2)
                    spacing: Theme.px(10)
                    visible: !root.gridMode && win.selected !== ""
                    height: Theme.px(26)

                    readonly property string hue: { const r = Wallpaper.hueRevision; return Wallpaper.hueOf(win.selected); }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const n = String(win.shown.length);
                            let i = String(win.wallIndex + 1);
                            while (i.length < n.length) i = "0" + i;
                            return i + " / " + n;
                        }
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1; height: Theme.px(12)
                        color: Qt.rgba(1, 1, 1, 0.25)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, win.width * 0.5)
                        text: Wallpaper.fileName(win.selected)
                        color: "white"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.Medium
                        elide: Text.ElideMiddle
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: caption.hue !== ""
                        width: Theme.px(9); height: width; radius: width / 2
                        color: Hue.find(caption.hue)?.color ?? "transparent"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: caption.hue !== ""
                        text: Wallpaper.hueName(caption.hue).toLowerCase()
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: win.selected === Wallpaper.current
                        width: curText.implicitWidth + Theme.px(14)
                        height: Theme.px(20)
                        radius: height / 2
                        color: Theme.accent
                        Text {
                            id: curText
                            anchors.centerIn: parent
                            text: "na pulpicie"
                            color: Theme.bg
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall - 1
                        }
                    }
                }
                }

                // ── Grid (G): the classic view, with the crop frame for this monitor
                GlassPanel {
                    id: gridPanel
                    visible: root.gridMode && (gridPanel.shown || gridPanel.opacity > 0.001)
                    motion: true
                    shown: stage.shown && root.gridMode
                    originX: win.width / 2
                    originY: toolbar.y + toolbar.height
                    width: Math.round(Math.min(Theme.px(1180), win.width - stage.margin * 2))
                    x: Math.round((win.width - width) / 2)
                    y: stage.contentTop
                    height: Math.max(Theme.px(160), stage.contentBottom - stage.contentTop)
                    radius: Theme.radiusLarge

                    MouseArea { anchors.fill: parent; enabled: gridPanel.shown }

                    GridView {
                        id: grid
                        anchors.fill: parent
                        anchors.margins: Theme.panelPadding
                        focus: win.tab === 1 && root.gridMode
                        clip: true
                        model: win.shown
                        currentIndex: -1
                        onCurrentIndexChanged: if (grid.currentIndex >= 0) win.wallIndex = grid.currentIndex
                        keyNavigationEnabled: false
                        boundsBehavior: Flickable.StopAtBounds
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: Theme.animMs

                        // ≥ 2 columns, ~220 px each; thumbnails stay 16:9 (with a crop frame on
                        // monitors whose shape differs, see CropFrame below).
                        readonly property int columns: Math.max(2, Math.floor(width / Theme.px(220)))
                        cellWidth: Math.floor(width / columns)
                        cellHeight: Math.round((cellWidth - Theme.gap * 2) * 9 / 16) + 30 + Theme.gap * 2

                        Keys.onPressed: event => win.gridKey(event)

                        // Selection pill, concentric with the thumbnail inside it.
                        highlight: Rectangle {
                            radius: win.cellRadius
                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.75)
                        }

                        delegate: Item {
                            id: cell
                            required property string modelData
                            required property int index
                            readonly property bool isCurrentWallpaper: cell.modelData === Wallpaper.current
                            readonly property bool isSelected: GridView.isCurrentItem
                            width: grid.cellWidth
                            height: grid.cellHeight

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.gap
                                spacing: 4

                                // Thumbnail + active ring (accent, 2 px, 3 px gap, outside the image).
                                Item {
                                    id: frameBox
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    scale: hover.pressed ? Theme.pressScale : (hover.containsMouse ? 1.02 : 1)
                                    Behavior on scale { NumberAnimation { duration: Theme.pressMs * 1.5; easing.type: Easing.OutQuad } }

                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: -(win.ringGap + win.ringWidth)
                                        radius: win.thumbRadius + win.ringGap + win.ringWidth
                                        color: "transparent"
                                        border.width: win.ringWidth
                                        border.color: Theme.accent
                                        opacity: cell.isCurrentWallpaper ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                    }

                                    ClippingRectangle {
                                        id: frame
                                        anchors.fill: parent
                                        radius: win.thumbRadius
                                        color: Theme.bgAlt
                                        border.width: 1
                                        border.color: Theme.glassEdge

                                        Image {
                                            id: thumb
                                            anchors.fill: parent
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                            smooth: true
                                            sourceSize: Qt.size(384, 216)
                                            source: Wallpaper.toUrl(cell.modelData)
                                            opacity: status === Image.Ready ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                        }

                                        // What this monitor will actually show (centre crop), e.g. a
                                        // narrow vertical strip on a portrait monitor.
                                        CropFrame {
                                            anchors.fill: thumb
                                            visible: thumb.status === Image.Ready
                                            imageAspect: thumb.implicitHeight > 0 ? thumb.implicitWidth / thumb.implicitHeight : 0
                                            screenAspect: win.screenAspect
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: thumb.status !== Image.Ready
                                            text: thumb.status === Image.Error ? "󰋩  nieczytelny plik" : "…"
                                            color: Theme.fgDim
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontSizeSmall
                                        }

                                        // Badge on the active wallpaper
                                        Rectangle {
                                            visible: cell.isCurrentWallpaper
                                            anchors { top: parent.top; right: parent.right; margins: 6 }
                                            width: 22; height: 22; radius: 11
                                            color: Theme.accent
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰄬"
                                                color: Theme.bg
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall
                                            }
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: Wallpaper.fileName(cell.modelData)
                                    color: cell.isCurrentWallpaper ? Theme.accent : (cell.isSelected ? Theme.fg : Theme.fgDim)
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideMiddle
                                }
                            }

                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.preview = cell.modelData
                                onExited: if (win.preview === cell.modelData) win.preview = ""
                                onClicked: {
                                    win.wallIndex = cell.index;
                                    win.apply(cell.modelData, false);
                                }
                                onDoubleClicked: win.apply(cell.modelData, true)
                            }
                        }
                    }
                }

                // Empty state (Tapety)
                ColumnLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: stage.contentTop + (stage.contentBottom - stage.contentTop - height) / 2
                    width: Math.min(parent.width - 40, 520)
                    visible: win.shown.length === 0 && !Wallpaper.scanning
                    opacity: stageReveal.value
                    spacing: Theme.gap

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.hueFilter !== "" && Wallpaper.hueAnalyzing ? "󰑓" : "󰸉"
                        color: Theme.fg
                        opacity: 0.6
                        font.family: Theme.fontMono
                        font.pixelSize: 48
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: Wallpaper.files.length === 0
                            ? "Brak tapet w " + Wallpaper.prettyPath(Wallpaper.wallpaperDir)
                            : win.wq !== "" ? "Brak tapet dla „" + wallSearch.text.trim() + "”"
                            : root.hueFilter !== "" && Wallpaper.hueAnalyzing
                                ? "Analizuję kolory tapet… " + Wallpaper.hueKnown + " / " + Wallpaper.hueTotal
                            : root.recentOnly && root.hueFilter === "" ? "Nie zmieniano jeszcze tapety"
                            : "Brak tapet w tym kolorze"
                        color: "white"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeLarge
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: Wallpaper.files.length === 0
                            ? "Wrzuć tam pliki .jpg, .png, .webp lub .bmp (podkatalogi też działają), a pojawią się tutaj."
                            : "C – pokaż wszystkie"
                        color: Qt.rgba(1, 1, 1, 0.7)
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                // ── Key hints
                Row {
                    id: hints
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: win.height - height - Math.max(Theme.px(18), Math.round(win.height * 0.025))
                    spacing: Theme.gap * 2.5
                    opacity: stage.lateHints
                    transform: Translate { y: Theme.reduceMotion ? 0 : (1 - stage.lateHints) * Theme.px(12) }
                    Repeater {
                        model: {
                            const all = [["←→", root.gridMode ? "wybierz" : "przewiń"], ["↵", "zastosuj"],
                                         ["R", "losowa"], ["G", root.gridMode ? "karuzela" : "siatka"],
                                         ["H", "ostatnie"], ["P", "pokaz"], ["[ ]", "kolor"],
                                         ["/", "szukaj"], ["Esc", "zamknij"]];
                            const fit = Math.max(3, Math.floor(win.width / Theme.px(140)));
                            return all.length <= fit ? all : all.slice(0, fit - 1).concat([all[all.length - 1]]);
                        }
                        delegate: KeyHint {
                            required property var modelData
                            keys: modelData[0]
                            label: modelData[1]
                            labelColor: Qt.rgba(1, 1, 1, 0.75)
                        }
                    }
                }
            }

            // ─────────────────────────────────────────────── apply morph
            // The applied card, drawn on top of everything, grows from its rect in the deck to
            // the full screen: position and size interpolate along springCurve (≈ 1 %
            // overshoot), the shear and the corner radius go to 0 on the way. Once it covers
            // the screen it fades, revealing the desktop whose Background has been running its
            // own transition underneath since the start.
            Item {
                id: morph
                z: 100
                property string path: ""
                property var from: ({ x: 0, y: 0, w: 0, h: 0, skew: 0, radius: 0 })
                property real u: 0               // linear time 0 → 1
                property real fade: 1
                readonly property real p: CM.springCurve(morph.u)
                readonly property var r: CM.lerpRect(morph.from, { x: 0, y: 0, w: win.width, h: win.height }, morph.p)
                readonly property real skew: morph.from.skew * (1 - Math.min(1, morph.p))

                visible: morph.path !== "" && morph.fade > 0.001
                x: morph.r.x
                y: morph.r.y
                width: morph.r.w
                height: morph.r.h
                opacity: morph.fade

                function start(path: string, from: var): void {
                    anim.stop();
                    morph.from = from;
                    morph.path = path;
                    morph.u = 0;
                    morph.fade = 1;
                    anim.start();
                }
                function cancel(): void {
                    anim.stop();
                    morph.path = "";
                    carousel.hiddenIndex = -1;
                    root.applying = false;
                }

                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, morph.skew, 0, -morph.skew * morph.height / 2,
                                         0, 1, 0, 0,
                                         0, 0, 1, 0,
                                         0, 0, 0, 1)
                }

                ParallelAnimation {
                    id: anim
                    NumberAnimation { target: morph; property: "u"; from: 0; to: 1; duration: 420 }
                    SequentialAnimation {
                        PauseAnimation { duration: 340 }
                        NumberAnimation { target: morph; property: "fade"; to: 0; duration: 220; easing.type: Easing.InOutQuad }
                    }
                    onFinished: morph.cancel()
                }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: morph.from.radius * (1 - Math.min(1, morph.p))
                    color: Theme.bgAlt

                    // The card's own thumbnail (same URL and decode size → straight from the
                    // pixmap cache), then a screen-sized decode on top once it is ready.
                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: false
                        cache: true
                        smooth: true
                        sourceSize.height: Theme.thumbHeight
                        source: Wallpaper.toUrl(morph.path)
                    }
                    Image {
                        id: morphHi
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        smooth: true
                        sourceSize: Qt.size(Math.round(win.width * win.dpr / 2), Math.round(win.height * win.dpr / 2))
                        source: Wallpaper.toUrl(morph.path)
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                }
            }
        }
    }
}
