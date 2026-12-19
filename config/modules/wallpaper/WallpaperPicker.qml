import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Wallpaper picker overlay. Open/close via ShellState.wallpaperPickerOpen
// (qs -c hyprshell ipc call wallpaper togglePicker).
//
// Keys: arrows/Tab – move, Enter – apply and close, R – random, / – search,
// Esc – clear search / close. Click – apply, double-click – apply and close.
Scope {
    id: root

    function close(): void { ShellState.wallpaperPickerOpen = false }

    LazyLoader {
        active: ShellState.wallpaperPickerOpen

        PanelWindow {
            id: win
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-wallpaper-picker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property string query: ""
            readonly property var shown: {
                const q = win.query.trim().toLowerCase();
                const all = Array.from(Wallpaper.files);
                return q === "" ? all : all.filter(p => Wallpaper.fileName(p).toLowerCase().includes(q));
            }
            // Path under the mouse or keyboard selection – previewed behind the panel.
            property string preview: ""
            readonly property string selected: grid.currentIndex >= 0 && grid.currentIndex < win.shown.length
                ? win.shown[grid.currentIndex] : ""

            Component.onCompleted: {
                win.selectCurrent();
                Wallpaper.rescan();
            }

            function selectCurrent(): void {
                const i = win.shown.indexOf(Wallpaper.current);
                grid.currentIndex = i >= 0 ? i : (win.shown.length > 0 ? 0 : -1);
                if (i >= 0) grid.positionViewAtIndex(i, GridView.Center);
            }
            onShownChanged: win.selectCurrent()

            function apply(path: string, closeAfter: bool): void {
                if (path !== "") Wallpaper.set(path);
                if (closeAfter) root.close();
            }

            function randomize(): void {
                Wallpaper.random();
                const i = win.shown.indexOf(Wallpaper.current);
                if (i >= 0) grid.currentIndex = i;
            }

            function handleKey(event): bool {
                const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                switch (event.key) {
                case Qt.Key_Escape:
                    if (search.text !== "") { search.text = ""; grid.forceActiveFocus(); }
                    else root.close();
                    return true;
                case Qt.Key_Left:
                    if (search.activeFocus && search.text !== "") return false;
                    grid.moveCurrentIndexLeft(); return true;
                case Qt.Key_Right:
                    if (search.activeFocus && search.text !== "") return false;
                    grid.moveCurrentIndexRight(); return true;
                case Qt.Key_Up:
                    grid.moveCurrentIndexUp(); return true;
                case Qt.Key_Down:
                    grid.moveCurrentIndexDown(); return true;
                case Qt.Key_Tab:
                    if (grid.count > 0) grid.currentIndex = (grid.currentIndex + 1) % grid.count;
                    return true;
                case Qt.Key_Backtab:
                    if (grid.count > 0) grid.currentIndex = (grid.currentIndex - 1 + grid.count) % grid.count;
                    return true;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    win.apply(win.selected, true); return true;
                case Qt.Key_R:
                    if (ctrl || !search.activeFocus) { win.randomize(); return true; }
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

            // Live preview of the hovered / selected wallpaper behind a dim layer; click outside closes.
            Image {
                id: previewImage
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize: Qt.size(Math.round(win.width / 2), Math.round(win.height / 2))
                source: Wallpaper.toUrl(win.preview || win.selected)
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: panel
                width: Math.min(980, win.width - 80)
                height: Math.min(640, win.height - 80)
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

                    // Header: title + folder, search field
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 1.5

                        Text {
                            text: "󰸉"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge + 6
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: "Wallpapers"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeLarge
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Wallpaper.prettyPath(Wallpaper.wallpaperDir)
                                    + (Wallpaper.files.length > 0 ? "  ·  " + Wallpaper.files.length : "")
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideMiddle
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 260
                            implicitHeight: 34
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
                                        text: "Filter  ( / )"
                                        color: Theme.fgDim
                                        font: search.font
                                    }

                                    Keys.onPressed: event => { event.accepted = win.handleKey(event) }
                                }
                            }
                        }
                    }

                    // Thumbnails
                    GridView {
                        id: grid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        focus: true
                        model: win.shown
                        currentIndex: -1
                        keyNavigationEnabled: false
                        boundsBehavior: Flickable.StopAtBounds
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: Theme.animMs

                        readonly property int columns: Math.max(1, Math.floor(width / 220))
                        cellWidth: Math.floor(width / columns)
                        cellHeight: Math.round((cellWidth - Theme.gap * 2) * 9 / 16) + 30 + Theme.gap * 2

                        Component.onCompleted: forceActiveFocus()

                        Keys.onPressed: event => {
                            if (win.handleKey(event)) {
                                event.accepted = true;
                                return;
                            }
                            // Start typing anywhere to filter.
                            const ctrl = (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) !== 0;
                            if (!ctrl && event.text.length === 1 && event.text.trim() !== "") {
                                search.forceActiveFocus();
                                search.insert(search.cursorPosition, event.text);
                                event.accepted = true;
                            }
                        }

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

                                    Text {
                                        anchors.centerIn: parent
                                        visible: thumb.status !== Image.Ready
                                        text: thumb.status === Image.Error ? "󰋩  unreadable" : "…"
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

                    // Footer: key hints
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap * 2

                        Repeater {
                            model: [
                                ["↵", "apply & close"], ["click", "apply"], ["R", "random"],
                                ["/", "filter"], ["Esc", "close"]
                            ]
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
                            text: Wallpaper.fileName(Wallpaper.current)
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: 280
                        }
                    }
                }

                // Empty state
                ColumnLayout {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 40, 520)
                    anchors.verticalCenterOffset: 10
                    visible: grid.count === 0 && !Wallpaper.scanning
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
                            ? "No wallpapers match \"" + win.query + "\""
                            : "No wallpapers found in " + Wallpaper.prettyPath(Wallpaper.wallpaperDir)
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: Wallpaper.files.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: "Put .jpg, .png, .webp or .bmp images there (subfolders work too) and they will show up here."
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }
        }
    }
}
