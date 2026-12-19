import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Appearance panel ("Wygląd") with two tabs:
//   Motywy – colour themes (palette + paired wallpaper) and "Z tapety" (colours from the wallpaper)
//   Tapety – wallpaper grid
// Open/close via ShellState.wallpaperPickerOpen / ShellState.toggleAppearance(tab)
// (qs -c hyprshell ipc call theme togglePicker | wallpaper togglePicker).
//
// Keys: Ctrl+Tab / Ctrl+Shift+Tab or 1 / 2 – switch tab, arrows/Tab – move,
// Enter – apply and close (Shift+Enter on Motywy: colours only, keep the wallpaper),
// R – random wallpaper, / – search, Esc – clear search / close.
// Click – apply (Shift+click on a theme: colours only), double-click – apply and close.
Scope {
    id: root

    // Referencing ThemeService here creates it at startup: it restores the saved palette,
    // syncs Hyprland borders and registers the "theme" IPC target.
    readonly property bool themeServiceReady: ThemeService.ready

    function close(): void { ShellState.wallpaperPickerOpen = false }

    LazyLoader {
        active: ShellState.wallpaperPickerOpen

        PanelWindow {
            id: win
            // The monitor that had focus when the panel opened (ShellState.overlayScreen):
            // the panel is sized for it and the previews are cropped like on it.
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-wallpaper-picker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            // This monitor's aspect ratio (logical size, rotation included): portrait < 1.
            readonly property real screenAspect: win.width > 0 && win.height > 0 ? win.width / win.height : 16 / 9
            readonly property bool portrait: win.screenAspect < 1
            // Narrow panel: compact header and footer.
            readonly property bool compact: panel.width < Theme.px(760)

            // 0 = Motywy, 1 = Tapety
            readonly property int tab: ShellState.appearanceTab === 0 ? 0 : 1
            readonly property GridView activeGrid: win.tab === 0 ? themeGrid : grid

            property string query: ""
            readonly property string q: win.query.trim().toLowerCase()

            // ---- Tapety
            readonly property var shown: {
                const all = Array.from(Wallpaper.files);
                return win.q === "" ? all : all.filter(p => Wallpaper.fileName(p).toLowerCase().includes(win.q));
            }
            readonly property string selected: grid.currentIndex >= 0 && grid.currentIndex < win.shown.length
                ? win.shown[grid.currentIndex] : ""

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

            // Path under the mouse or keyboard selection – previewed behind the panel.
            property string preview: ""
            readonly property string previewPath: win.preview
                || (win.tab === 0 ? win.themeWallpaper(win.selectedTheme) : win.selected)

            Component.onCompleted: {
                win.selectCurrent();
                win.selectCurrentTheme();
                Wallpaper.rescan();
                ThemeService.reload();
                win.activeGrid.forceActiveFocus();
            }

            function setTab(t: int): void {
                ShellState.appearanceTab = t;
                win.preview = "";
            }
            onTabChanged: win.activeGrid.forceActiveFocus()

            function selectCurrent(): void {
                const i = win.shown.indexOf(Wallpaper.current);
                grid.currentIndex = i >= 0 ? i : (win.shown.length > 0 ? 0 : -1);
                if (i >= 0) grid.positionViewAtIndex(i, GridView.Center);
            }
            onShownChanged: win.selectCurrent()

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

            function applyTheme(t: var, withWallpaper: bool, closeAfter: bool): void {
                if (t) {
                    if (t.auto) ThemeService.fromWallpaper();
                    else ThemeService.apply(t.id, withWallpaper);
                }
                if (closeAfter) root.close();
            }

            function randomize(): void {
                Wallpaper.random();
                const i = win.shown.indexOf(Wallpaper.current);
                if (i >= 0) grid.currentIndex = i;
            }

            function handleKey(event): bool {
                const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                const g = win.activeGrid;
                switch (event.key) {
                case Qt.Key_Escape:
                    if (search.text !== "") { search.text = ""; g.forceActiveFocus(); }
                    else root.close();
                    return true;
                case Qt.Key_1:
                case Qt.Key_2:
                    if (search.activeFocus || ctrl) return false;
                    win.setTab(event.key === Qt.Key_1 ? 0 : 1);
                    return true;
                case Qt.Key_Left:
                    if (search.activeFocus && search.text !== "") return false;
                    g.moveCurrentIndexLeft(); return true;
                case Qt.Key_Right:
                    if (search.activeFocus && search.text !== "") return false;
                    g.moveCurrentIndexRight(); return true;
                case Qt.Key_Up:
                    g.moveCurrentIndexUp(); return true;
                case Qt.Key_Down:
                    g.moveCurrentIndexDown(); return true;
                case Qt.Key_Tab:
                    if (ctrl) { win.setTab(1 - win.tab); return true; }
                    if (g.count > 0) g.currentIndex = (g.currentIndex + 1) % g.count;
                    return true;
                case Qt.Key_Backtab:
                    if (ctrl) { win.setTab(1 - win.tab); return true; }
                    if (g.count > 0) g.currentIndex = (g.currentIndex - 1 + g.count) % g.count;
                    return true;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (win.tab === 0) win.applyTheme(win.selectedTheme, !shift, true);
                    else win.apply(win.selected, true);
                    return true;
                case Qt.Key_R:
                    if (win.tab === 1 && (ctrl || !search.activeFocus)) { win.randomize(); return true; }
                    return false;
                case Qt.Key_F:
                    if (ctrl) { search.forceActiveFocus(); return true; }
                    break;
                case Qt.Key_Slash:
                    if (!search.activeFocus) { search.forceActiveFocus(); return true; }
                    return false;
                }
                return false;
            }

            // Shared key handler of both grids: shortcuts first, then start typing anywhere to search.
            function gridKey(event): void {
                if (win.handleKey(event)) {
                    event.accepted = true;
                    return;
                }
                const mod = (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) !== 0;
                if (!mod && event.text.length === 1 && event.text.trim() !== "") {
                    search.forceActiveFocus();
                    search.insert(search.cursorPosition, event.text);
                    event.accepted = true;
                }
            }

            // Live preview of the hovered / selected wallpaper behind a dim layer; click outside closes.
            Image {
                id: previewImage
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize: Qt.size(Math.round(win.width / 2), Math.round(win.height / 2))
                source: Wallpaper.toUrl(win.previewPath)
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.45)
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: panel
                // Relative to the monitor: ≤ 94 % of its width; portrait monitors get a taller panel.
                width: Math.round(Math.min(Theme.px(1040), win.width * 0.94, win.width - 24))
                height: Math.round(Math.min(win.portrait ? Theme.px(1100) : Theme.px(680), win.height * 0.86))
                anchors.centerIn: parent
                radius: Theme.radius
                color: Theme.bg
                border.width: 1
                border.color: Theme.surfaceHi

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.padding * 1.5
                    spacing: Theme.gap

                    // Header: title + info, tabs, search field
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 1.5

                        Text {
                            text: win.tab === 0 ? "󰏘" : "󰸉"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge + 6
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: "Wygląd"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeLarge
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                text: win.tab === 0
                                    ? (ThemeService.mode === "wallpaper"
                                        ? "Kolory z tapety"
                                        : (ThemeService.currentTheme ? ThemeService.currentTheme.name : ThemeService.current))
                                      + "  ·  motywy: " + ThemeService.themes.length
                                    : Wallpaper.prettyPath(Wallpaper.wallpaperDir)
                                      + (Wallpaper.files.length > 0 ? "  ·  " + Wallpaper.files.length : "")
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideMiddle
                            }
                        }

                        // Tabs
                        Rectangle {
                            implicitWidth: tabsRow.implicitWidth + 8
                            implicitHeight: Theme.px(34)
                            radius: Theme.radiusSmall
                            color: Theme.bgAlt

                            Row {
                                id: tabsRow
                                anchors.centerIn: parent
                                spacing: 4

                                Repeater {
                                    model: [["󰏘", "Motywy", "1"], ["󰸉", "Tapety", "2"]]
                                    delegate: Rectangle {
                                        id: tabButton
                                        required property var modelData
                                        required property int index
                                        readonly property bool active: win.tab === tabButton.index
                                        width: tabLabel.implicitWidth + Theme.px(20)
                                        height: Theme.px(26)
                                        radius: Theme.radiusSmall - 2
                                        color: tabButton.active ? Theme.accent : (tabHover.containsMouse ? Theme.surface : "transparent")
                                        Behavior on color { ColorAnimation { duration: Theme.animMs } }

                                        Text {
                                            id: tabLabel
                                            anchors.centerIn: parent
                                            // Very narrow panel: icon only.
                                            text: panel.width < Theme.px(560) ? tabButton.modelData[0]
                                                : tabButton.modelData[0] + "  " + tabButton.modelData[1]
                                            color: tabButton.active ? Theme.bg : Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.bold: tabButton.active
                                        }

                                        MouseArea {
                                            id: tabHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.setTab(tabButton.index)
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: win.compact ? Math.max(Theme.px(110), panel.width * 0.24) : Theme.px(240)
                            implicitHeight: Theme.px(34)
                            radius: Theme.radiusSmall
                            color: Theme.surface
                            border.width: search.activeFocus ? 1 : 0
                            border.color: Theme.accent

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.padding
                                anchors.rightMargin: Theme.padding
                                spacing: Theme.gap

                                Text {
                                    text: ""
                                    color: search.activeFocus ? Theme.accent : Theme.fgDim
                                    font.family: Theme.font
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
                                    onTextChanged: win.query = text

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: search.text === ""
                                        text: "Szukaj  ( / )"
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

                        // ------------------------------------------------ Motywy
                        GridView {
                            id: themeGrid
                            anchors.fill: parent
                            visible: win.tab === 0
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

                            highlight: Rectangle {
                                radius: Theme.radius
                                color: Theme.surface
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

                                    Rectangle {
                                        id: themeFrame
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Theme.radiusSmall
                                        color: card.pal && card.pal.bg ? card.pal.bg : Theme.bgAlt
                                        border.width: card.isActive ? 3 : (card.isSelected || cardHover.containsMouse ? 1 : 0)
                                        border.color: card.isActive ? Theme.accent : Theme.surfaceHi
                                        clip: true
                                        scale: cardHover.containsMouse ? 1.03 : 1
                                        Behavior on scale { NumberAnimation { duration: Theme.animMs } }

                                        Image {
                                            id: themeThumb
                                            anchors.fill: parent
                                            anchors.margins: themeFrame.border.width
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
                                            font.family: Theme.font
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
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fontSizeSmall
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: card.isAuto ? "󰸉" : (card.modelData.dark ? "󰖔" : "󰖨")
                                            color: card.isActive ? Theme.accent : Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: card.modelData.name
                                            color: card.isActive ? Theme.accent : (card.isSelected ? Theme.fg : Theme.fgDim)
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.bold: card.isActive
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
                            visible: win.tab === 0 && themeGrid.count === 0
                            text: "Brak motywów pasujących do \"" + win.query + "\""
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }

                        // ------------------------------------------------ Tapety
                        GridView {
                            id: grid
                            anchors.fill: parent
                            visible: win.tab === 1
                            focus: win.tab === 1
                            clip: true
                            model: win.shown
                            currentIndex: -1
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

                            highlight: Rectangle {
                                radius: Theme.radius
                                color: Theme.surface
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

                                    Rectangle {
                                        id: frame
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Theme.radiusSmall
                                        color: Theme.bgAlt
                                        border.width: cell.isCurrentWallpaper ? 3 : (cell.isSelected || hover.containsMouse ? 1 : 0)
                                        border.color: cell.isCurrentWallpaper ? Theme.accent : Theme.surfaceHi
                                        clip: true
                                        scale: hover.containsMouse ? 1.03 : 1
                                        Behavior on scale { NumberAnimation { duration: Theme.animMs } }

                                        Image {
                                            id: thumb
                                            anchors.fill: parent
                                            anchors.margins: frame.border.width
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
                                            font.family: Theme.font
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
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fontSizeSmall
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
                                        grid.currentIndex = cell.index;
                                        win.apply(cell.modelData, false);
                                    }
                                    onDoubleClicked: win.apply(cell.modelData, true)
                                }
                            }
                        }

                        // Empty state (Tapety)
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 40, 520)
                            visible: win.tab === 1 && grid.count === 0 && !Wallpaper.scanning
                            spacing: Theme.gap

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰸉"
                                color: Theme.surfaceHi
                                font.family: Theme.font
                                font.pixelSize: 48
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: Wallpaper.files.length > 0
                                    ? "Brak tapet pasujących do \"" + win.query + "\""
                                    : "Brak tapet w " + Wallpaper.prettyPath(Wallpaper.wallpaperDir)
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: Wallpaper.files.length === 0
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: "Wrzuć tam pliki .jpg, .png, .webp lub .bmp (podkatalogi też działają), a pojawią się tutaj."
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }

                    // Footer: key hints
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 2

                        Repeater {
                            // Narrow panel: only the first three hints.
                            model: (win.tab === 0
                                ? [["↵", "zastosuj i zamknij"], ["⇧↵", "tylko kolory"], ["klik", "zastosuj"],
                                   ["1 2", "karty"], ["Esc", "zamknij"]]
                                : [["↵", "zastosuj i zamknij"], ["klik", "zastosuj"], ["R", "losowa"],
                                   ["/", "szukaj"], ["1 2", "karty"], ["Esc", "zamknij"]]).slice(0, win.compact ? 3 : 6)
                            delegate: RowLayout {
                                id: hint
                                required property var modelData
                                spacing: 6
                                Rectangle {
                                    implicitWidth: keyLabel.implicitWidth + 12
                                    implicitHeight: keyLabel.implicitHeight + 4
                                    radius: 4
                                    color: Theme.surface
                                    Text {
                                        id: keyLabel
                                        anchors.centerIn: parent
                                        text: hint.modelData[0]
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                }
                                Text {
                                    text: hint.modelData[1]
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: win.tab === 0
                                ? (ThemeService.mode === "wallpaper" ? "tryb: z tapety" : "tryb: motyw")
                                : Wallpaper.fileName(Wallpaper.current)
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: win.compact ? Theme.px(140) : Theme.px(280)
                        }
                    }
                }
            }
        }
    }
}
