import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"

// Application launcher overlay. Open/close via ShellState.launcherOpen
// (qs -c hyprshell ipc call shell toggleLauncher).
Scope {
    id: root

    function close(): void { ShellState.launcherOpen = false }

    // Lower score = better match, -1 = no match.
    function score(entry, q: string): int {
        const name = (entry.name || "").toLowerCase();
        if (q === "") return 0;
        if (name === q) return 0;
        if (name.startsWith(q)) return 1;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 2;
        if (name.includes(q)) return 3;
        const generic = (entry.genericName || "").toLowerCase();
        if (generic.includes(q)) return 4;
        const keywords = Array.from(entry.keywords || []).join(" ").toLowerCase();
        if (keywords.includes(q)) return 5;
        const extra = ((entry.comment || "") + " " + (entry.id || "")).toLowerCase();
        if (extra.includes(q)) return 6;
        // Fuzzy: all query characters appear in order in the name.
        let i = 0;
        for (const c of name) {
            if (c === q[i]) i++;
            if (i === q.length) return 7;
        }
        return -1;
    }

    // First recognised main category (freedesktop menu spec) → short Polish label.
    readonly property var categoryNames: ({
        AudioVideo: "Multimedia", Audio: "Dźwięk", Video: "Wideo", Development: "Programowanie",
        Education: "Edukacja", Game: "Gry", Graphics: "Grafika", Network: "Internet",
        Office: "Biuro", Science: "Nauka", Settings: "Ustawienia", System: "System",
        Utility: "Narzędzia"
    })
    function categoryLabel(cats): string {
        for (const c of Array.from(cats || [])) {
            if (root.categoryNames[c]) return root.categoryNames[c];
        }
        return "";
    }

    function filter(q: string): var {
        q = q.trim().toLowerCase();
        const apps = Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay);
        const scored = [];
        for (const e of apps) {
            const s = root.score(e, q);
            if (s >= 0) scored.push({ entry: e, s: s });
        }
        scored.sort((a, b) => a.s - b.s || a.entry.name.localeCompare(b.entry.name));
        return scored.map(x => x.entry);
    }

    LazyLoader {
        active: ShellState.launcherOpen

        PanelWindow {
            id: win
            // The monitor that had focus when the launcher opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-launcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            // Sizes follow this monitor's logical size (portrait / small / HiDPI screens).
            readonly property bool portrait: win.height > win.width
            readonly property int rowH: Theme.px(54)
            // Rows visible in the list (PageUp / PageDown step).
            readonly property int pageRows: Math.max(1, Math.floor(list.height / (win.rowH + list.spacing)) - 1)

            property string query: ""
            property var results: root.filter(win.query)

            function launch(entry): void {
                if (!entry) return;
                entry.execute();
                root.close();
            }

            // Dim background; clicking outside closes.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.35)
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: panel
                // Never wider than 92 % / taller than 70 % of the screen; portrait monitors
                // get a taller list (more rows), landscape ones the classic ~8 rows.
                width: Math.round(Math.min(Theme.px(640), win.width * 0.92))
                height: Math.round(Math.min(win.portrait ? Theme.px(54) * 14 + Theme.px(70) : Theme.px(500),
                                            win.height * 0.7))
                anchors.horizontalCenter: parent.horizontalCenter
                // 18 % from the top, but always fully on screen.
                y: Math.round(Math.max(Theme.barHeight + Theme.gap,
                                       Math.min(parent.height * 0.18, (parent.height - height) / 2)))
                radius: Theme.radius
                color: Theme.bg
                border.width: 1
                border.color: Theme.surfaceHi

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.padding
                    spacing: Theme.gap

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(42)
                        radius: Theme.radiusSmall
                        color: Theme.surface

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.padding
                            anchors.rightMargin: Theme.padding
                            spacing: Theme.gap

                            Text {
                                text: ""
                                color: Theme.accent
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeLarge
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeLarge
                                clip: true
                                focus: true
                                Component.onCompleted: forceActiveFocus()

                                onTextChanged: {
                                    win.query = text;
                                    list.currentIndex = 0;
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: "Search applications…"
                                    color: Theme.fgDim
                                    font: search.font
                                }

                                Keys.onPressed: event => {
                                    switch (event.key) {
                                    case Qt.Key_Escape:
                                        root.close();
                                        break;
                                    case Qt.Key_Down:
                                    case Qt.Key_Tab:
                                        if (list.count > 0) list.currentIndex = (list.currentIndex + 1) % list.count;
                                        break;
                                    case Qt.Key_Up:
                                    case Qt.Key_Backtab:
                                        if (list.count > 0) list.currentIndex = (list.currentIndex - 1 + list.count) % list.count;
                                        break;
                                    case Qt.Key_PageDown:
                                        list.currentIndex = Math.min(list.count - 1, list.currentIndex + win.pageRows);
                                        break;
                                    case Qt.Key_PageUp:
                                        list.currentIndex = Math.max(0, list.currentIndex - win.pageRows);
                                        break;
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        win.launch(win.results[list.currentIndex]);
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }
                        }
                    }

                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: win.results
                        currentIndex: 0
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: Theme.animMs / 2
                        keyNavigationEnabled: false

                        highlight: Rectangle {
                            radius: Theme.radiusSmall
                            color: Theme.surface
                        }

                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            width: list.width
                            height: win.rowH

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: list.currentIndex = row.index
                                onClicked: win.launch(row.modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.padding
                                anchors.rightMargin: Theme.padding
                                spacing: Theme.padding + 2

                                // Theme icon → absolute path → letter tile (common/AppIcon.qml)
                                AppIcon {
                                    Layout.alignment: Qt.AlignVCenter
                                    size: Theme.px(34)
                                    icon: row.modelData.icon || ""
                                    name: row.modelData.name || ""
                                    scale: row.ListView.isCurrentItem ? 1.08 : 1.0
                                    Behavior on scale { NumberAnimation { duration: Theme.animMs } }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: row.modelData.name
                                        color: row.ListView.isCurrentItem ? Theme.accent : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize
                                        font.bold: row.ListView.isCurrentItem
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.modelData.genericName || row.modelData.comment || ""
                                        visible: text !== ""
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall
                                        elide: Text.ElideRight
                                    }
                                }

                                // Main freedesktop category as a small tag
                                Rectangle {
                                    readonly property string label: root.categoryLabel(row.modelData.categories)
                                    visible: label !== ""
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: catText.implicitWidth + Theme.padding
                                    implicitHeight: catText.implicitHeight + 4
                                    radius: height / 2
                                    color: row.ListView.isCurrentItem ? Theme.surfaceHi : Theme.surface

                                    Text {
                                        id: catText
                                        anchors.centerIn: parent
                                        text: parent.label
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall - 1
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: list.count === 0
                            text: "No matching applications"
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }
            }
        }
    }
}
