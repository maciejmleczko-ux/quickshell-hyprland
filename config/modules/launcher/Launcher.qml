import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import "../../common"

// Application launcher overlay. Open/close via ShellState.launcherOpen
// (qs -c hyprshell ipc call shell toggleLauncher).
//
// A glass sheet that drops out of the Dynamic Island: top-centre, just below the island,
// scaling / fading from the island's bottom edge and retreating into it on close. Its
// height follows the number of results (spring), the list fades out at scrolled edges.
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

    // Keeps the window alive while the exit animation plays (common/Presence.qml).
    Presence {
        id: presence
        open: ShellState.launcherOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            // The monitor that had focus when the launcher opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-launcher"
            WlrLayershell.layer: WlrLayer.Overlay
            // While closing: no keyboard grab and clicks go through (never block input
            // during the exit animation).
            WlrLayershell.keyboardFocus: win.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.shown ? null : passThrough
            Region { id: passThrough }

            // false for the first frame, so the sheet animates in from the island.
            property bool ready: false
            Component.onCompleted: win.ready = true
            readonly property bool shown: win.ready && ShellState.launcherOpen
            onShownChanged: if (win.shown) {
                search.forceActiveFocus();
                search.selectAll();
            }

            // Sizes follow this monitor's logical size (portrait / small / HiDPI screens).
            readonly property bool portrait: win.height > win.width
            readonly property int searchH: Theme.px(48)
            readonly property int rowH: Theme.px(56)
            readonly property int rowGap: Theme.px(2)
            readonly property int maxRows: win.portrait ? 12 : 8
            // Rows visible in the list (PageUp / PageDown step).
            readonly property int pageRows: Math.max(1, Math.floor(list.height / (win.rowH + win.rowGap)) - 1)
            // Corner radius of everything inset by panelPadding inside the sheet (concentric).
            readonly property int innerRadius: Theme.concentric(Theme.radiusLarge, Theme.panelPadding)

            property string query: ""
            property var results: root.filter(win.query)

            function launch(entry): void {
                if (!entry) return;
                entry.execute();
                root.close();
            }

            // Light dim behind the sheet; clicking outside closes.
            Scrim {
                shown: win.shown
                onDismissed: root.close()
            }

            GlassPanel {
                id: panel
                motion: true
                shown: win.shown
                // Grows out of / retreats into the island's bottom edge.
                originX: win.width / 2
                originY: Theme.barAtBottom ? panel.y : Theme.islandBottom

                // Never wider than 92 % of the screen.
                width: Math.round(Math.min(Theme.px(640), win.width * 0.92))
                x: Math.round((win.width - width) / 2)
                // Just below the island.
                y: Theme.overlayTop + Theme.gap + Theme.px(4)

                // Height follows the result count (empty state ≈ 2 rows), capped by the screen.
                readonly property real listH: list.count === 0
                    ? win.rowH * 2
                    : Math.min(list.count, win.maxRows) * (win.rowH + win.rowGap) - win.rowGap
                height: Math.round(Math.min(Theme.panelPadding * 2 + win.searchH + Theme.gap + listH,
                                            win.height - y - Theme.px(24)))
                Behavior on height { enabled: !Theme.reduceMotion && win.shown; PanelSpring {} }

                // Swallow clicks so they don't reach the scrim.
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.panelPadding
                    spacing: Theme.gap

                    // ── Search field ──
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: win.searchH
                        radius: win.innerRadius
                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.padding + Theme.px(4)
                            anchors.rightMargin: Theme.padding + Theme.px(4)
                            spacing: Theme.padding

                            Text {
                                text: "\uf002"
                                color: search.text !== "" ? Theme.accent : Theme.fgDim
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeLarge
                                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeLarge + Theme.fontPx(2)
                                font.letterSpacing: Theme.tracking(font.pixelSize)
                                clip: true
                                focus: true
                                Component.onCompleted: forceActiveFocus()

                                onTextChanged: {
                                    win.query = text;
                                    list.currentIndex = 0;
                                    list.positionViewAtBeginning();
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: "Szukaj aplikacji"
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
                                    // Keep the keyboard selection in view.
                                    if (list.count > 0) list.positionViewAtIndex(list.currentIndex, ListView.Contain);
                                    event.accepted = true;
                                }
                            }

                            // Result count, tabular figures.
                            Text {
                                visible: search.text !== "" && list.count > 0
                                text: list.count
                                color: Theme.fgDim
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }

                    // ── Results ──
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: list
                            anchors.fill: parent
                            clip: true
                            model: win.results
                            currentIndex: 0
                            spacing: win.rowGap
                            boundsBehavior: Flickable.StopAtBounds
                            keyNavigationEnabled: false
                            highlightFollowsCurrentItem: false

                            // Scroll edge fade instead of a hard cut (mask below); two offscreen
                            // layers, so none in the low performance mode (plain clip).
                            layer.enabled: !Theme.reduceTransparency
                            layer.effect: OpacityMask { maskSource: fadeMask }

                            // Selected row: a surface pill that glides with a spring.
                            highlight: Rectangle {
                                width: list.width
                                height: win.rowH
                                y: list.currentItem ? list.currentItem.y : 0
                                radius: win.innerRadius
                                color: Theme.surface
                                Behavior on y { enabled: !Theme.reduceMotion; PanelSpring {} }
                            }

                            delegate: Item {
                                id: row
                                required property var modelData
                                required property int index
                                readonly property bool selected: row.ListView.isCurrentItem
                                width: list.width
                                height: win.rowH

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: list.currentIndex = row.index
                                    onClicked: win.launch(row.modelData)
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.padding
                                    anchors.rightMargin: Theme.padding + Theme.px(2)
                                    spacing: Theme.padding + Theme.px(2)
                                    // Press feedback.
                                    scale: rowMouse.pressed ? Theme.pressScale : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

                                    // Theme icon → absolute path → letter tile (common/AppIcon.qml)
                                    AppIcon {
                                        Layout.alignment: Qt.AlignVCenter
                                        size: Theme.px(36)
                                        icon: row.modelData.icon || ""
                                        name: row.modelData.name || ""
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: Theme.px(1)

                                        Text {
                                            Layout.fillWidth: true
                                            text: row.modelData.name
                                            color: Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                                            font.weight: row.selected ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: row.modelData.genericName || row.modelData.comment || ""
                                            visible: text !== ""
                                            color: Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                            elide: Text.ElideRight
                                        }
                                    }

                                    // Main freedesktop category as a small chip
                                    Rectangle {
                                        readonly property string label: root.categoryLabel(row.modelData.categories)
                                        visible: label !== "" && list.width > Theme.px(360)
                                        Layout.alignment: Qt.AlignVCenter
                                        implicitWidth: catText.implicitWidth + Theme.padding * 1.4
                                        implicitHeight: catText.implicitHeight + Theme.px(6)
                                        radius: height / 2
                                        color: row.selected ? Theme.surfaceHi : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.6)
                                        Behavior on color { ColorAnimation { duration: Theme.animMs } }

                                        Text {
                                            id: catText
                                            anchors.centerIn: parent
                                            text: parent.label
                                            color: Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Medium
                                            font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
                                        }
                                    }
                                }
                            }
                        }

                        // Opacity mask of the list: fades the top / bottom 18 px when there is
                        // more content beyond that edge.
                        Item {
                            id: fadeMask
                            anchors.fill: list
                            visible: false
                            layer.enabled: list.layer.enabled

                            readonly property real fade: Math.min(Theme.px(18), height / 4)
                            readonly property real edge: height > 0 ? fade / height : 0
                            property real topFade: list.atYBeginning ? 0 : 1
                            property real bottomFade: list.atYEnd ? 0 : 1
                            Behavior on topFade { NumberAnimation { duration: Theme.animMs } }
                            Behavior on bottomFade { NumberAnimation { duration: Theme.animMs } }

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 1 - fadeMask.topFade) }
                                    GradientStop { position: fadeMask.edge; color: "black" }
                                    GradientStop { position: 1 - fadeMask.edge; color: "black" }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 1 - fadeMask.bottomFade) }
                                }
                            }
                        }

                        // Empty state
                        Column {
                            anchors.centerIn: parent
                            width: parent.width - Theme.padding * 2
                            visible: list.count === 0
                            spacing: Theme.px(4)

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: win.query.trim() !== "" ? "Brak wyników dla „" + win.query.trim() + "”" : "Brak aplikacji"
                                color: Theme.fg
                                elide: Text.ElideMiddle
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: win.query.trim() !== ""
                                    ? "Spróbuj innej nazwy, kategorii albo słowa kluczowego."
                                    : "Nie znaleziono żadnych plików .desktop."
                                color: Theme.fgDim
                                wrapMode: Text.WordWrap
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                            }
                        }
                    }
                }
            }
        }
    }
}
