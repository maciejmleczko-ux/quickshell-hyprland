import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"

// Keyboard shortcut cheat sheet (SUPER + / or SUPER + F1).
// Open/close via ShellState.cheatsheetOpen (qs -c hyprshell ipc call shell toggleCheatsheet).
//
// `groups` below MUST mirror the binds in hypr/hyprshell.conf and hypr/hyprshell.lua
// (same combos, Hyprland key names). `keys` = alternative combos for one action,
// `then` = a key pressed afterwards inside a shell menu (not a Hyprland bind).
Scope {
    id: root

    readonly property var groups: [
        { title: "Aplikacje", icon: "󰀻", items: [
            { keys: ["SUPER + D", "SUPER + SPACE"], desc: "Launcher aplikacji" }
        ] },
        { title: "Wygląd", icon: "󰏘", items: [
            { keys: ["SUPER + T"], desc: "Panel „Wygląd” – motywy" },
            { keys: ["SUPER + SHIFT + T"], desc: "Następny motyw" },
            { keys: ["SUPER + CTRL + T"], desc: "Poprzedni motyw" },
            { keys: ["SUPER + ALT + T"], desc: "Motyw z bieżącej tapety" },
            { keys: ["SUPER + W"], desc: "Panel „Wygląd” – tapety" },
            { keys: ["SUPER + SHIFT + W"], desc: "Losowa tapeta" },
            { keys: ["SUPER + CTRL + W"], desc: "Następna tapeta" },
            { keys: ["SUPER + CTRL + SHIFT + W"], desc: "Poprzednia tapeta" }
        ] },
        { title: "Powiadomienia", icon: "󰂚", items: [
            { keys: ["SUPER + N"], desc: "Zamknij najnowsze powiadomienie" },
            { keys: ["SUPER + ALT + N"], desc: "Akcja najnowszego powiadomienia" },
            { keys: ["SUPER + CTRL + N"], desc: "Wyczyść wszystkie powiadomienia" },
            { keys: ["SUPER + SHIFT + N"], desc: "Nie przeszkadzać (DND)" }
        ] },
        { title: "Multimedia", icon: "󰝚", items: [
            { keys: ["XF86AudioPlay", "XF86AudioPause", "SUPER + ALT + SPACE"], desc: "Odtwarzaj / pauza" },
            { keys: ["XF86AudioNext", "SUPER + ALT + Right"], desc: "Następny utwór" },
            { keys: ["XF86AudioPrev", "SUPER + ALT + Left"], desc: "Poprzedni utwór" },
            { keys: ["XF86AudioStop"], desc: "Zatrzymaj odtwarzanie" },
            { keys: ["XF86AudioRaiseVolume", "SUPER + ALT + Up"], desc: "Głośniej" },
            { keys: ["XF86AudioLowerVolume", "SUPER + ALT + Down"], desc: "Ciszej" },
            { keys: ["XF86AudioMute", "SUPER + ALT + M"], desc: "Wycisz dźwięk" },
            { keys: ["XF86AudioMicMute", "SUPER + ALT + SHIFT + M"], desc: "Wycisz mikrofon" },
            { keys: ["XF86MonBrightnessUp", "SUPER + ALT + SHIFT + Up"], desc: "Jaśniej" },
            { keys: ["XF86MonBrightnessDown", "SUPER + ALT + SHIFT + Down"], desc: "Ciemniej" }
        ] },
        { title: "Wyspa", icon: "󰍜", items: [
            { keys: ["SUPER + I"], desc: "Rozwiń / zwiń odtwarzacz na wyspie" },
            { keys: ["SUPER + SHIFT + B"], desc: "Ukryj / pokaż pasek" }
        ] },
        { title: "System", icon: "󰒓", items: [
            { keys: ["SUPER + slash", "SUPER + F1"], desc: "Ta ściąga" },
            { keys: ["SUPER + SHIFT + R"], desc: "Przeładuj (lub uruchom) powłokę" }
        ] },
        { title: "Zasilanie", icon: "󰐥", items: [
            { keys: ["SUPER + Escape"], desc: "Menu zasilania" },
            { keys: ["SUPER + CTRL + L"], desc: "Zablokuj ekran" },
            { keys: ["SUPER + CTRL + S"], desc: "Uśpij" },
            { keys: ["SUPER + Escape"], then: "E", desc: "Wyloguj" },
            { keys: ["SUPER + Escape"], then: "R", desc: "Uruchom ponownie" },
            { keys: ["SUPER + Escape"], then: "P", desc: "Wyłącz" }
        ] }
    ]

    // Hyprland key name → label on the keycap.
    readonly property var keyLabels: ({
        SUPER: "Super", SHIFT: "Shift", CTRL: "Ctrl", ALT: "Alt", SPACE: "Spacja",
        Escape: "Esc", slash: "/", Right: "→", Left: "←", Up: "↑", Down: "↓",
        XF86AudioPlay: "⏯ Play", XF86AudioPause: "⏯ Pause", XF86AudioNext: "⏭ Next",
        XF86AudioPrev: "⏮ Prev", XF86AudioStop: "⏹ Stop", XF86AudioRaiseVolume: "Vol +",
        XF86AudioLowerVolume: "Vol −", XF86AudioMute: "Mute", XF86AudioMicMute: "Mic mute",
        XF86MonBrightnessUp: "Jasność +", XF86MonBrightnessDown: "Jasność −"
    })
    function label(k: string): string { return root.keyLabels[k] ?? k }

    function close(): void { ShellState.cheatsheetOpen = false }

    // Groups filtered by the search text (matches description or key labels).
    function filtered(q: string): var {
        q = q.trim().toLowerCase();
        if (q === "") return root.groups;
        const out = [];
        for (const g of root.groups) {
            const titleHit = g.title.toLowerCase().includes(q);
            const items = g.items.filter(it => {
                if (titleHit || it.desc.toLowerCase().includes(q)) return true;
                const keys = it.keys.join(" ") + " " + (it.then ?? "");
                const labels = keys.split(/[\s+]+/).map(k => root.label(k)).join(" ");
                return (keys + " " + labels).toLowerCase().includes(q);
            });
            if (items.length > 0) out.push({ title: g.title, icon: g.icon, items: items });
        }
        return out;
    }

    // Split groups into `n` columns of similar height (greedy by item count).
    function columns(gs: var, n: int): var {
        const cols = [];
        const h = [];
        for (let i = 0; i < n; i++) { cols.push([]); h.push(0); }
        for (const g of gs) {
            let best = 0;
            for (let i = 1; i < n; i++) if (h[i] < h[best]) best = i;
            cols[best].push(g);
            h[best] += g.items.length + 2;
        }
        return cols.filter(c => c.length > 0);
    }

    // One keycap (inline components can't see `root`, so the label is passed in).
    component Keycap: Rectangle {
        property string label: ""
        implicitWidth: Math.max(implicitHeight, capText.implicitWidth + 12)
        implicitHeight: capText.implicitHeight + 6
        radius: 5
        color: Theme.bg
        border.width: 1
        border.color: Theme.surfaceHi

        // Bottom edge, like a physical key.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 1
            height: 2
            radius: 1
            color: Theme.surfaceHi
        }
        Text {
            id: capText
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: parent.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    LazyLoader {
        active: ShellState.cheatsheetOpen

        PanelWindow {
            id: win
            // The monitor that had focus when the sheet opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-cheatsheet"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property string query: ""
            readonly property var shown: root.filtered(win.query)
            // 1 column below ~900 px of panel (portrait / small screens), 2 normally,
            // 3 on very wide screens (≥ 2400 logical px, e.g. 3440×1440 ultrawide).
            readonly property bool wide: win.width / Theme.uiScale >= 2400
            readonly property int columnCount: win.wide ? 3 : panel.width >= Theme.px(900) ? 2 : 1
            // Narrow panel: shorter header (no "Esc" hint, narrower search field).
            readonly property bool narrow: panel.width < Theme.px(640)

            // Dim background; clicking outside closes.
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.5)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: Math.round(Math.min(win.wide ? Theme.px(1600) : Theme.px(1080), win.width - Math.min(80, win.width * 0.06)))
                height: Math.min(win.height - Math.min(100, win.height * 0.08), header.implicitHeight + flick.contentHeight + Theme.padding * 4)
                radius: Theme.radius * 1.5
                color: Theme.bg
                border.width: 1
                border.color: Theme.surfaceHi

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.padding * 2
                    spacing: Theme.padding

                    RowLayout {
                        id: header
                        Layout.fillWidth: true
                        spacing: Theme.padding

                        Text {
                            text: "󰌌"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge + 6
                        }
                        Text {
                            // Elides instead of pushing the search field off a narrow panel.
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            text: "Skróty klawiszowe"
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge + 2
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }

                        // Search
                        Rectangle {
                            Layout.preferredWidth: win.narrow ? Math.max(Theme.px(120), panel.width * 0.32) : Theme.px(260)
                            implicitHeight: 32
                            radius: Theme.radiusSmall
                            color: Theme.surface

                            TextInput {
                                id: search
                                anchors.fill: parent
                                anchors.leftMargin: Theme.padding
                                anchors.rightMargin: Theme.padding
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.fg
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.bg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                clip: true
                                focus: true
                                Component.onCompleted: forceActiveFocus()
                                onTextChanged: {
                                    win.query = text;
                                    flick.contentY = 0;
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: "  Szukaj…"
                                    color: Theme.fgDim
                                    font: search.font
                                }

                                Keys.onPressed: event => {
                                    const page = flick.height * 0.8;
                                    const maxY = Math.max(0, flick.contentHeight - flick.height);
                                    switch (event.key) {
                                    case Qt.Key_Escape:
                                        if (search.text !== "") search.text = "";
                                        else root.close();
                                        break;
                                    case Qt.Key_Down:
                                        flick.contentY = Math.min(maxY, flick.contentY + 40);
                                        break;
                                    case Qt.Key_Up:
                                        flick.contentY = Math.max(0, flick.contentY - 40);
                                        break;
                                    case Qt.Key_PageDown:
                                        flick.contentY = Math.min(maxY, flick.contentY + page);
                                        break;
                                    case Qt.Key_PageUp:
                                        flick.contentY = Math.max(0, flick.contentY - page);
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }
                        }
                        Text {
                            visible: !win.narrow
                            text: "Esc – zamknij"
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }

                    Flickable {
                        id: flick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: width
                        contentHeight: Math.max(cols.implicitHeight, empty.visible ? 60 : 0)
                        boundsBehavior: Flickable.StopAtBounds

                        Text {
                            id: empty
                            anchors.centerIn: parent
                            visible: win.shown.length === 0
                            text: "Brak pasujących skrótów"
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }

                        Row {
                            id: cols
                            width: flick.width
                            spacing: Theme.padding * 1.5

                            Repeater {
                                model: root.columns(win.shown, win.columnCount)

                                delegate: Column {
                                    id: col
                                    required property var modelData
                                    width: (cols.width - cols.spacing * (win.columnCount - 1)) / win.columnCount
                                    spacing: Theme.padding * 1.5

                                    Repeater {
                                        model: col.modelData

                                        // One group card
                                        delegate: Rectangle {
                                            id: card
                                            required property var modelData
                                            width: col.width
                                            implicitHeight: cardCol.implicitHeight + Theme.padding * 2
                                            radius: Theme.radius
                                            color: Theme.bgAlt
                                            border.width: 1
                                            border.color: Theme.surface

                                            Column {
                                                id: cardCol
                                                x: Theme.padding
                                                y: Theme.padding
                                                width: card.width - Theme.padding * 2
                                                spacing: 6

                                                RowLayout {
                                                    width: parent.width
                                                    spacing: Theme.gap
                                                    Text {
                                                        text: card.modelData.icon
                                                        color: Theme.accent
                                                        font.family: Theme.font
                                                        font.pixelSize: Theme.fontSizeLarge
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: card.modelData.title
                                                        color: Theme.accent
                                                        font.family: Theme.font
                                                        font.pixelSize: Theme.fontSize
                                                        font.bold: true
                                                    }
                                                }

                                                Repeater {
                                                    model: card.modelData.items

                                                    // One shortcut: description … keycaps
                                                    delegate: RowLayout {
                                                        id: entry
                                                        required property var modelData
                                                        width: cardCol.width
                                                        spacing: Theme.padding

                                                        Text {
                                                            Layout.fillWidth: true
                                                            Layout.alignment: Qt.AlignVCenter
                                                            text: entry.modelData.desc
                                                            color: Theme.fg
                                                            font.family: Theme.font
                                                            font.pixelSize: Theme.fontSizeSmall + 1
                                                            wrapMode: Text.Wrap
                                                        }

                                                        Flow {
                                                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                                            Layout.maximumWidth: cardCol.width * 0.62
                                                            Layout.preferredWidth: Math.min(implicitWidthHint, cardCol.width * 0.62)
                                                            layoutDirection: Qt.RightToLeft
                                                            spacing: 4

                                                            // Flow has no implicitWidth; estimate it from its children.
                                                            property real implicitWidthHint: {
                                                                let w = 0;
                                                                for (let i = 0; i < children.length; i++) w += children[i].implicitWidth + spacing;
                                                                return w;
                                                            }

                                                            // RightToLeft: build the pieces in reverse order.
                                                            Repeater {
                                                                model: {
                                                                    const parts = [];
                                                                    entry.modelData.keys.forEach((combo, ci) => {
                                                                        if (ci > 0) parts.push({ sep: "/" });
                                                                        combo.split(" + ").forEach((k, ki) => {
                                                                            if (ki > 0) parts.push({ sep: "+" });
                                                                            parts.push({ key: k });
                                                                        });
                                                                    });
                                                                    if (entry.modelData.then) {
                                                                        parts.push({ sep: "→" });
                                                                        parts.push({ key: entry.modelData.then });
                                                                    }
                                                                    return parts.reverse();
                                                                }

                                                                delegate: Item {
                                                                    id: piece
                                                                    required property var modelData
                                                                    implicitWidth: piece.modelData.key !== undefined ? cap.implicitWidth : sepText.implicitWidth
                                                                    implicitHeight: cap.implicitHeight
                                                                    width: implicitWidth
                                                                    height: implicitHeight

                                                                    Keycap {
                                                                        id: cap
                                                                        visible: piece.modelData.key !== undefined
                                                                        label: root.label(piece.modelData.key ?? "")
                                                                    }
                                                                    Text {
                                                                        id: sepText
                                                                        anchors.verticalCenter: parent.verticalCenter
                                                                        visible: piece.modelData.sep !== undefined
                                                                        text: piece.modelData.sep ?? ""
                                                                        color: Theme.fgDim
                                                                        font.family: Theme.font
                                                                        font.pixelSize: Theme.fontSizeSmall
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
