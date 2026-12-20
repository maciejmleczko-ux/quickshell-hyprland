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
            { keys: ["SUPER + CTRL + SHIFT + W"], desc: "Poprzednia tapeta" },
            { keys: ["SUPER + CTRL + ALT + W"], desc: "Pokaz slajdów tapet (wł. / wył.)" }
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
            { keys: ["XF86MonBrightnessDown", "SUPER + ALT + SHIFT + Down"], desc: "Ciemniej" },
            { keys: ["SUPER + O"], desc: "Panel multimediów" },
            { keys: ["SUPER + SHIFT + O"], desc: "Panel multimediów – tekst piosenki" }
        ] },
        { title: "Wyspa", icon: "󰍜", items: [
            { keys: ["SUPER + I"], desc: "Rozwiń / zwiń odtwarzacz na wyspie" },
            { keys: ["SUPER + SHIFT + B"], desc: "Ukryj / pokaż pasek" },
            { keys: ["SUPER + ALT + W"], desc: "Karta pogody na wyspie" }
        ] },
        { title: "Narzędzia", icon: "󰔛", items: [
            { keys: ["SUPER + A"], desc: "Panel boczny" },
            { keys: ["SUPER + SHIFT + A"], desc: "Panel boczny – notatki" },
            { keys: ["SUPER + CTRL + A"], desc: "Panel boczny – kalendarz" },
            { keys: ["SUPER + ALT + P"], desc: "Pomodoro: start / pauza" },
            { keys: ["SUPER + ALT + S"], desc: "Stoper: start / pauza" },
            { keys: ["SUPER + CTRL + P"], desc: "Minutnik 25 min" },
            { keys: ["SUPER + CTRL + E"], desc: "Edycja pulpitu – widżety" },
            { keys: ["SUPER + CTRL + O"], desc: "Bieżące okno nieprzezroczyste / z powrotem" }
        ] },
        { title: "Dock", icon: "󰍹", items: [
            { keys: ["SUPER + SHIFT + D"], desc: "Pokaż / ukryj dock" }
        ] },
        { title: "System", icon: "󰒓", items: [
            { keys: ["SUPER + slash", "SUPER + F1"], desc: "Ta ściąga" },
            { keys: ["SUPER + comma"], desc: "Ustawienia (motyw, skala, okna, terminal …)" },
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
        Escape: "Esc", slash: "/", comma: ",", Right: "→", Left: "←", Up: "↑", Down: "↓",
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
    // A physical-looking key: lighter top face, a darker 2 px "skirt" along the bottom edge.
    component Keycap: Rectangle {
        property string label: ""
        implicitWidth: Math.max(implicitHeight, capText.implicitWidth + Theme.px(12))
        implicitHeight: capText.implicitHeight + Theme.px(8)
        radius: Theme.px(6)
        color: Theme.surfaceHi

        // Key face, lifted 2 px above the skirt.
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: 2
            radius: parent.radius
            color: Theme.surface
            border.width: 1
            border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
        }
        Text {
            id: capText
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: parent.label
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    // Keeps the window alive while the exit animation plays (common/Presence.qml).
    Presence {
        id: presence
        open: ShellState.cheatsheetOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            // The monitor that had focus when the sheet opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-cheatsheet"
            WlrLayershell.layer: WlrLayer.Overlay
            // While closing: no keyboard grab, clicks go through.
            WlrLayershell.keyboardFocus: win.presented ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.presented ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: win.ready = true
            // Open and past the first frame (drives the enter / exit animation).
            readonly property bool presented: win.ready && ShellState.cheatsheetOpen
            onPresentedChanged: if (win.presented) search.forceActiveFocus()

            property string query: ""
            readonly property var shown: root.filtered(win.query)
            // 1 column below ~900 px of panel (portrait / small screens), 2 normally,
            // 3 on very wide screens (≥ 2400 logical px, e.g. 3440×1440 ultrawide).
            readonly property bool wide: win.width / Theme.uiScale >= 2400
            readonly property int columnCount: win.wide ? 3 : panel.width >= Theme.px(900) ? 2 : 1
            // Narrow panel: shorter header (no "Esc" hint, narrower search field).
            readonly property bool narrow: panel.width < Theme.px(640)

            // Light dim behind the sheet; clicking outside closes.
            Scrim {
                shown: win.presented
                onDismissed: root.close()
            }

            // Glass sheet, centred; scales / fades out of the island and back into it.
            GlassPanel {
                id: panel
                motion: true
                shown: win.presented
                originX: win.width / 2
                originY: Theme.barAtBottom ? win.height - Theme.islandBottom : Theme.islandBottom
                width: Math.round(Math.min(win.wide ? Theme.px(1600) : Theme.px(1080), win.width - Math.min(80, win.width * 0.06)))
                height: Math.round(Math.min(win.height - Math.min(100, win.height * 0.08), header.implicitHeight + flick.contentHeight + Theme.panelPadding * 2 + Theme.padding * 3))
                x: Math.round((win.width - width) / 2)
                y: Math.round((win.height - height) / 2)
                radius: Theme.radiusLarge

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.panelPadding + Theme.padding
                    spacing: Theme.padding + Theme.px(2)

                    RowLayout {
                        id: header
                        Layout.fillWidth: true
                        spacing: Theme.padding

                        Text {
                            text: "󰌌"
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeTitle + Theme.fontPx(2)
                        }
                        Text {
                            // Elides instead of pushing the search field off a narrow panel.
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            text: "Skróty klawiszowe"
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeTitle
                            font.weight: Font.DemiBold
                            font.letterSpacing: Theme.tracking(Theme.fontSizeTitle)
                        }
                        Item { Layout.fillWidth: true }

                        // Search
                        Rectangle {
                            Layout.preferredWidth: win.narrow ? Math.max(Theme.px(120), panel.width * 0.32) : Theme.px(260)
                            implicitHeight: Theme.px(34)
                            radius: height / 2
                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)
                            border.width: search.activeFocus ? 1 : 0
                            border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6)

                            Text {
                                id: searchGlyph
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.padding + Theme.px(2)
                                anchors.verticalCenter: parent.verticalCenter
                                text: "\uf002"
                                color: search.text !== "" ? Theme.accent : Theme.fgDim
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize
                            }

                            TextInput {
                                id: search
                                anchors.fill: parent
                                anchors.leftMargin: searchGlyph.anchors.leftMargin + searchGlyph.implicitWidth + Theme.gap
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
                                    text: "Szukaj skrótu"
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
                        Row {
                            visible: !win.narrow
                            spacing: Theme.px(6)
                            Keycap { anchors.verticalCenter: parent.verticalCenter; label: "Esc" }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "zamknij"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
                            }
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
                            text: "Brak skrótów dla „" + win.query.trim() + "”"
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
                                            implicitHeight: cardCol.implicitHeight + Theme.padding * 2 + Theme.px(4)
                                            // Concentric with the sheet (inset by its padding).
                                            radius: Theme.concentric(Theme.radiusLarge, Theme.panelPadding)
                                            color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.55)
                                            border.width: 1
                                            border.color: Theme.glassEdge

                                            Column {
                                                id: cardCol
                                                x: Theme.padding + Theme.px(2)
                                                y: Theme.padding + Theme.px(2)
                                                width: card.width - x * 2
                                                spacing: Theme.px(7)

                                                RowLayout {
                                                    width: parent.width
                                                    spacing: Theme.gap
                                                    Text {
                                                        text: card.modelData.icon
                                                        color: Theme.accent
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: Theme.fontSizeLarge
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: card.modelData.title
                                                        color: Theme.fg
                                                        font.family: Theme.font
                                                        font.pixelSize: Theme.fontSize
                                                        font.weight: Font.DemiBold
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
                                                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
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
                                                                        font.family: Theme.fontMono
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
