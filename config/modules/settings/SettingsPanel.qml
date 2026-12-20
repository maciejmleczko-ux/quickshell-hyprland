import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Settings panel ("Ustawienia"): SUPER + , · right click on the cog in the bar · the cog in
// the sidebar rail · qs -c luashell ipc call shell toggleSettings
//                     qs -c luashell ipc call shell openSettings bar
//
// A glass sheet that drops out of the Dynamic Island, with a section rail on the left
// (Wygląd, Pasek, Pulpit, Usługi, Okna, Terminal) and grouped inset rows on the right: labels left,
// controls right. Everything is stored in ~/.config/luashell/settings.json (services/
// Settings.qml) and applied live; the window rounding goes to Hyprland through
// services/HyprSettings.qml.
//
// Keys: Esc – close (in a text field: leave the field) · Ctrl+1…6 or Ctrl+Tab – sections ·
// Tab – next control · arrows on a focused slider / segmented control.
Scope {
    id: root

    // Referencing the services creates them at startup: HyprSettings applies the stored
    // window rounding, ThemeService restores the palette.
    readonly property bool hyprSettingsReady: HyprSettings.ready
    // Terminal keeps kitty / prompt colours in step with the theme (once applied).
    readonly property bool terminalReady: Terminal.detected
    readonly property bool themeServiceReady: ThemeService.ready

    readonly property var sections: [
        { id: "appearance", name: "Wygląd", code: 0xF03D8, // palette
          desc: "Motyw, skala, czcionki i przejście tapet" },
        { id: "bar", name: "Pasek", code: 0xF035C,         // menu
          desc: "Wyspa lub płaski pasek, położenie, zegar, aplikacje" },
        { id: "desktop", name: "Pulpit", code: 0xF0379,    // monitor
          desc: "Dock, widżety na pulpicie, wydajność i informacje o programie" },
        { id: "services", name: "Usługi", code: 0xF0590,   // weather-cloudy
          desc: "Pogoda, teksty piosenek, wizualizer" },
        { id: "windows", name: "Okna", code: 0xF05AD,      // window-maximize
          desc: "Rogi, przezroczystość wszystkich okien i aplikacji, przyciemnianie" },
        { id: "terminal", name: "Terminal", code: 0xF018D, // console
          desc: "Motyw, czcionka i wygląd kitty, znak zachęty powłoki" }
    ]
    // Keys reset by "Przywróć domyślne" in each section (Settings.defaults).
    readonly property var sectionKeys: ({
        appearance: ["uiScale", "fontScale", "uiFont", "monoFont", "wallpaperTransition"],
        windows: ["windowRounding", "windowRoundingManaged", "shellRoundingFollow", "windowOpacityManaged",
                  "windowActiveOpacity", "windowInactiveOpacity", "windowFullscreenOpacity", "windowDimManaged",
                  "windowDimInactive", "windowDimStrength", "windowAppOpacity"],
        bar: ["barStyle", "barPosition", "showSeconds", "workspaceCount", "barApps", "barAppsScope", "barAppsGroup"],
        desktop: ["dockEnabled", "dockAutoHide", "desktopWidgets", "desktopEditButton", "githubUser",
                  "performanceMode", "hyprEcoManaged"],
        services: ["weatherEnabled", "weatherCity", "weatherUnits", "lyricsEnabled", "visualizerEnabled"]
    })
    readonly property int sectionIndex: Math.max(0, root.sections.findIndex(s => s.id === ShellState.settingsSection))

    function close(): void { ShellState.settingsOpen = false }
    function setSection(i: int): void {
        const n = root.sections.length;
        ShellState.settingsSection = root.sections[((i % n) + n) % n].id;
    }
    function pct(v: real): string { return Math.round(v * 100) + " %" }

    // Keeps the window alive while the exit animation plays (common/Presence.qml).
    Presence {
        id: presence
        open: ShellState.settingsOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "luashell-settings"
            WlrLayershell.layer: WlrLayer.Overlay
            // While closing: no keyboard grab, clicks go through.
            WlrLayershell.keyboardFocus: win.presented ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.presented ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: {
                win.ready = true;
                HyprSettings.refresh();
            }
            readonly property bool presented: win.ready && ShellState.settingsOpen
            onPresentedChanged: if (win.presented) keyRoot.forceActiveFocus()

            // Narrow panel (portrait / small monitors): icon-only rail.
            readonly property bool compact: panel.width < Theme.px(760)

            Scrim {
                shown: win.presented
                onDismissed: root.close()
            }

            GlassPanel {
                id: panel
                motion: true
                shown: win.presented
                // Hangs just off the bar (below it, or above it with the bar at the bottom) and
                // grows out of / retreats into the island's inner edge.
                readonly property real barGap: Theme.gap + Theme.px(4)
                originX: win.width / 2
                originY: Theme.barAtBottom ? win.height - Theme.islandBottom : Theme.islandBottom
                width: Math.round(Math.min(Theme.px(940), win.width * 0.94, win.width - 24))
                height: Math.round(Math.min(Theme.px(1000), win.height - Theme.islandBottom - panel.barGap - Theme.px(24)))
                x: Math.round((win.width - width) / 2)
                y: Theme.barAtBottom ? win.height - Theme.islandBottom - panel.barGap - height
                                     : Theme.islandBottom + panel.barGap
                radius: Theme.radiusLarge

                // Swallow clicks so they don't reach the dimmer.
                MouseArea { anchors.fill: parent; enabled: panel.shown }

                // Focus scope for the panel's own keys (Esc, Ctrl+1…6).
                FocusScope {
                    id: keyRoot
                    anchors.fill: parent
                    focus: true

                    Keys.onPressed: event => {
                        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                        if (event.key === Qt.Key_Escape) {
                            root.close();
                        } else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                            root.setSection(event.key - Qt.Key_1);
                        } else if (ctrl && event.key === Qt.Key_Tab) {
                            root.setSection(root.sectionIndex + 1);
                        } else if (ctrl && event.key === Qt.Key_Backtab) {
                            root.setSection(root.sectionIndex - 1);
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    // ── Rail ──────────────────────────────────────────
                    Item {
                        id: rail
                        width: win.compact ? Theme.px(64) : Theme.px(212)
                        height: parent.height

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.panelPadding
                            anchors.topMargin: Theme.panelPadding + Theme.px(6)
                            spacing: Theme.px(4)

                            // Title
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: win.compact ? 0 : Theme.px(6)
                                Layout.bottomMargin: Theme.px(12)
                                spacing: Theme.px(10)
                                Glyph {
                                    Layout.alignment: win.compact ? Qt.AlignHCenter : Qt.AlignLeft
                                    Layout.fillWidth: win.compact
                                    code: 0xF0493 // cog
                                    size: Theme.fontSizeTitle + Theme.fontPx(2)
                                    color: Theme.accent
                                }
                                Text {
                                    visible: !win.compact
                                    Layout.fillWidth: true
                                    text: "Ustawienia"
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeTitle
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: Theme.tracking(Theme.fontSizeTitle)
                                    elide: Text.ElideRight
                                }
                            }

                            Repeater {
                                model: root.sections
                                delegate: Rectangle {
                                    id: railItem
                                    required property var modelData
                                    required property int index
                                    readonly property bool active: railItem.index === root.sectionIndex
                                    Layout.fillWidth: true
                                    implicitHeight: Theme.px(38)
                                    radius: Theme.concentric(Theme.radiusLarge, Theme.panelPadding)
                                    color: railItem.active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                         : railMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
                                         : "transparent"
                                    Behavior on color { ColorAnimation { duration: Theme.animMs } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: win.compact ? 0 : Theme.px(8)
                                        anchors.rightMargin: Theme.px(8)
                                        spacing: Theme.px(10)

                                        // Icon tile
                                        Rectangle {
                                            Layout.alignment: win.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                                            Layout.leftMargin: win.compact ? (railItem.width - width) / 2 : 0
                                            implicitWidth: Theme.px(26)
                                            implicitHeight: Theme.px(26)
                                            radius: Theme.px(7)
                                            color: railItem.active ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                                            Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                            Glyph {
                                                anchors.centerIn: parent
                                                code: railItem.modelData.code
                                                size: Theme.fontSize + Theme.fontPx(1)
                                                color: railItem.active ? Theme.bg : Theme.fgDim
                                            }
                                        }
                                        Text {
                                            visible: !win.compact
                                            Layout.fillWidth: true
                                            text: railItem.modelData.name
                                            color: railItem.active ? Theme.fg : Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize
                                            font.weight: railItem.active ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            visible: !win.compact
                                            text: "Ctrl " + (railItem.index + 1)
                                            color: Theme.fgDim
                                            opacity: railMouse.containsMouse || railItem.active ? 0.7 : 0
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                                            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                        }
                                    }

                                    MouseArea {
                                        id: railMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setSection(railItem.index)
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            // Where the settings live
                            Text {
                                visible: !win.compact
                                Layout.fillWidth: true
                                Layout.leftMargin: Theme.px(6)
                                text: "Zapisywane w\n" + Settings.path.replace(Quickshell.env("HOME") ?? "", "~")
                                color: Theme.fgDim
                                opacity: 0.75
                                wrapMode: Text.WrapAnywhere
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                                lineHeight: 1.15
                            }
                        }

                        // Hairline between rail and content
                        Rectangle {
                            anchors.right: parent.right
                            y: Theme.px(16)
                            width: 1
                            height: parent.height - Theme.px(32)
                            color: Theme.glassEdge
                        }
                    }

                    // ── Content ───────────────────────────────────────
                    Item {
                        id: content
                        anchors.left: rail.right
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        // Header: section name + description, close button
                        RowLayout {
                            id: header
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.leftMargin: Theme.px(24)
                            anchors.rightMargin: Theme.panelPadding + Theme.px(4)
                            anchors.topMargin: Theme.panelPadding + Theme.px(6)
                            spacing: Theme.px(10)

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Theme.px(1)
                                Text {
                                    text: root.sections[root.sectionIndex].name
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeTitle
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: Theme.tracking(Theme.fontSizeTitle)
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.sections[root.sectionIndex].desc
                                    color: Theme.fgDim
                                    elide: Text.ElideRight
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                            }

                            // Close
                            Rectangle {
                                implicitWidth: Theme.px(30)
                                implicitHeight: Theme.px(30)
                                radius: height / 2
                                color: closeMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)
                                                                : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
                                scale: closeMouse.pressed ? Theme.pressScale : 1
                                Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                                Glyph {
                                    anchors.centerIn: parent
                                    code: 0xF0156 // close
                                    size: Theme.fontSize + Theme.fontPx(1)
                                    color: Theme.fgDim
                                }
                                MouseArea {
                                    id: closeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.close()
                                }
                            }
                        }

                        Flickable {
                            id: flick
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: header.bottom
                            anchors.bottom: parent.bottom
                            anchors.topMargin: Theme.px(14)
                            clip: true
                            contentWidth: width
                            contentHeight: pages.implicitHeight + Theme.px(28)
                            boundsBehavior: Flickable.StopAtBounds
                            // Back to the top when the section changes.
                            Connections {
                                target: ShellState
                                function onSettingsSectionChanged(): void { flick.contentY = 0 }
                            }

                            ColumnLayout {
                                id: pages
                                x: Theme.px(24)
                                width: flick.width - Theme.px(24) - Theme.panelPadding - Theme.px(6)
                                spacing: 0

                                // ════════════════════════ Wygląd ════════════════════════
                                ColumnLayout {
                                    id: pageAppearance
                                    visible: root.sectionIndex === 0
                                    Layout.fillWidth: true
                                    spacing: Theme.px(22)

                                    // ── Motyw
                                    SettingsGroup {
                                        title: "Motyw"
                                        footer: "Kliknięcie ustawia motyw razem z jego tapetą, Shift + kliknięcie – same kolory. "
                                              + "„Z tapety” dobiera kolory do bieżącej tapety."

                                        Item {
                                            Layout.fillWidth: true
                                            implicitHeight: themeGrid.implicitHeight + Theme.px(28)
                                            ThemeGrid {
                                                id: themeGrid
                                                x: Theme.px(14)
                                                y: Theme.px(14)
                                                width: parent.width - Theme.px(28)
                                            }
                                        }
                                        SettingsRow {
                                            label: "Tapety"
                                            description: "Karuzela tapet, siatka z kadrowaniem, pokaz slajdów (SUPER + W)"
                                            PillButton {
                                                text: "Otwórz Wygląd"
                                                icon: 0xF02E9 // image
                                                variant: "accent"
                                                onClicked: ShellState.toggleAppearance(1)
                                            }
                                        }
                                        SettingsRow {
                                            label: "Przejście tapet"
                                            description: Theme.reduceMotion
                                                ? (Theme.envReduceMotion ? "LUASHELL_REDUCE_MOTION jest włączone" : "Tryb oszczędny (Pulpit → Wydajność)")
                                                  + " – zawsze krótkie przenikanie"
                                                : "Zmiana tapety na pulpicie: z karuzeli, pokazu slajdów i z terminala. "
                                                  + "„Koło” rośnie od zastosowanej karty"
                                            SegmentedControl {
                                                id: transitionSeg
                                                anchors.verticalCenter: parent.verticalCenter
                                                readonly property var keys: ["zoom", "fade", "wipe", "none"]
                                                model: ["Zoom", "Zanik", "Koło", "Brak"]
                                                currentIndex: Math.max(0, transitionSeg.keys.indexOf(Settings.wallpaperTransition))
                                                onSelected: i => Settings.wallpaperTransition = transitionSeg.keys[i]
                                            }
                                        }
                                    }

                                    // ── Skalowanie
                                    SettingsGroup {
                                        title: "Skalowanie"
                                        footer: "Zmiana działa po puszczeniu suwaka; strzałki i kółko myszy – od razu."

                                        SettingsRow {
                                            id: uiScaleRow
                                            label: "Skala interfejsu"
                                            description: Theme.uiScaleFromEnv
                                                ? "Ustawiona zmienną LUASHELL_UI_SCALE=" + Theme.envUiScale
                                                  + " – ma pierwszeństwo przed suwakiem. Usuń ją z konfiguracji Hyprlanda, aby skalować tutaj."
                                                : "Pasek, panele, odstępy i tekst"
                                            descriptionColor: Theme.uiScaleFromEnv ? Theme.warn : Theme.fgDim

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.pct(Theme.uiScaleFromEnv ? Theme.envUiScale : uiSlider.liveValue)
                                                color: uiSlider.dragging ? Theme.accent : Theme.fg
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSize
                                            }
                                            PillButton {
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: !Theme.uiScaleFromEnv && Math.abs(Number(Settings.uiScale) - 1) > 0.001
                                                text: "Domyślna"
                                                onClicked: Settings.uiScale = 1.0
                                            }

                                            below: ValueSlider {
                                                id: uiSlider
                                                Layout.fillWidth: true
                                                enabled: !Theme.uiScaleFromEnv
                                                from: 0.75; to: 1.75; stepSize: 0.05
                                                ticks: [1.0]
                                                value: Number(Settings.uiScale) || 1.0
                                                onCommitted: v => Settings.uiScale = v
                                            }
                                        }

                                        SettingsRow {
                                            label: "Skala czcionek"
                                            description: "Tylko tekst – mnożona przez skalę interfejsu"

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.pct(fontSlider.liveValue)
                                                color: fontSlider.dragging ? Theme.accent : Theme.fg
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSize
                                            }
                                            PillButton {
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: Math.abs(Number(Settings.fontScale) - 1) > 0.001
                                                text: "Domyślna"
                                                onClicked: Settings.fontScale = 1.0
                                            }

                                            below: [
                                                ValueSlider {
                                                    id: fontSlider
                                                    Layout.fillWidth: true
                                                    from: 0.8; to: 1.5; stepSize: 0.05
                                                    ticks: [1.0]
                                                    value: Number(Settings.fontScale) || 1.0
                                                    onCommitted: v => Settings.fontScale = v
                                                },
                                                // Live sample at the size the body text will have.
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: "Zażółć gęślą jaźń – tak wygląda tekst w panelach"
                                                    color: Theme.fgDim
                                                    elide: Text.ElideRight
                                                    font.family: Theme.font
                                                    font.pixelSize: Math.round(13 * Theme.uiScale * fontSlider.liveValue)
                                                }
                                            ]
                                        }
                                    }

                                    // ── Czcionki
                                    SettingsGroup {
                                        title: "Czcionki"

                                        FontRow {
                                            id: uiFontRow
                                            label: "Czcionka interfejsu"
                                            description: "Tytuły, opisy, przyciski, launcher"
                                            current: Settings.uiFont ?? ""
                                            family: Theme.font
                                            defaultFamily: Theme.defaultFont
                                            escapeTarget: keyRoot
                                            onPicked: f => Settings.uiFont = f
                                        }
                                        FontRow {
                                            id: monoFontRow
                                            label: "Czcionka o stałej szerokości"
                                            readonly property bool nerd: /nerd/i.test(Theme.fontMono)
                                            description: nerd
                                                ? "Ikony paska, zegar, liczby. Musi to być czcionka Nerd Font – inaczej ikony zamienią się w kwadraty."
                                                : "„" + Theme.fontMono + "” nie wygląda na czcionkę Nerd Font – ikony na pasku mogą być pustymi kwadratami."
                                            descriptionColor: nerd ? Theme.fgDim : Theme.warn
                                            current: Settings.monoFont ?? ""
                                            family: Theme.fontMono
                                            defaultFamily: Theme.defaultFontMono
                                            escapeTarget: keyRoot
                                            preferred: "Nerd Font"
                                            sample: "12:45  87%  " + String.fromCodePoint(0xF08C7, 0x20, 0xF057E, 0x20, 0xF0084, 0x20, 0xF05A9)
                                            onPicked: f => Settings.monoFont = f
                                        }
                                    }

                                    // ── Okna (moved to their own section)
                                    SettingsGroup {
                                        title: "Okna"
                                        SettingsRow {
                                            label: "Rogi i przezroczystość okien"
                                            description: "Zaokrąglenie, przezroczystość wszystkich okien i pojedynczych aplikacji, przyciemnianie nieaktywnych"
                                            PillButton {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "Otwórz Okna"
                                                icon: 0xF05AD // window-maximize
                                                variant: "accent"
                                                onClicked: ShellState.settingsSection = "windows"
                                            }
                                        }
                                    }

                                    SectionReset {
                                        note: "Skala, czcionki i przejście tapet. Motyw i tapeta zostają bez zmian."
                                        onConfirmed: Settings.reset(root.sectionKeys.appearance)
                                    }
                                }

                                // ════════════════════════ Pasek ════════════════════════
                                ColumnLayout {
                                    visible: root.sectionIndex === 1
                                    Layout.fillWidth: true
                                    spacing: Theme.px(22)

                                    SettingsGroup {
                                        title: "Pasek"
                                        footer: "Wyspa i płaski pasek mają te same sekcje; środek płaskiego paska nadal zachowuje się jak wyspa."

                                        SettingsRow {
                                            label: "Styl"
                                            description: "Pływająca wyspa albo pasek od krawędzi do krawędzi"
                                            SegmentedControl {
                                                anchors.verticalCenter: parent.verticalCenter
                                                model: ["Wyspa", "Płaski"]
                                                currentIndex: Settings.barStyle === "flat" ? 1 : 0
                                                onSelected: i => Settings.barStyle = i === 1 ? "flat" : "island"
                                            }
                                        }
                                        SettingsRow {
                                            label: "Położenie"
                                            description: "Panele wysuwają się zawsze od strony paska"
                                            SegmentedControl {
                                                anchors.verticalCenter: parent.verticalCenter
                                                model: ["Góra", "Dół"]
                                                currentIndex: Settings.barPosition === "bottom" ? 1 : 0
                                                onSelected: i => Settings.barPosition = i === 1 ? "bottom" : "top"
                                            }
                                        }
                                        SettingsRow {
                                            label: "Sekundy w zegarze"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.showSeconds !== false
                                                onToggled: v => Settings.showSeconds = v
                                            }
                                        }
                                        SettingsRow {
                                            label: "Obszary robocze na pasku"
                                            description: "Stałe miejsca 1…N; zajęte obszary o wyższych numerach pojawiają się same"
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: Math.round(wsSlider.liveValue)
                                                color: wsSlider.dragging ? Theme.accent : Theme.fg
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSize
                                            }
                                            ValueSlider {
                                                id: wsSlider
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: Theme.px(170)
                                                from: 1; to: 10; stepSize: 1
                                                value: Number(Settings.workspaceCount) || 6
                                                onCommitted: v => Settings.workspaceCount = Math.round(v)
                                            }
                                        }
                                    }

                                    SettingsGroup {
                                        title: "Aplikacje"
                                        footer: "Klik – przełącza na okno (kolejny klik: następne okno aplikacji), środkowy – nowe okno, prawy – menu, kółko – kolejne okna."

                                        SettingsRow {
                                            label: "Aplikacje na pasku"
                                            description: "Ikony otwartych okien obok kropek obszarów roboczych"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.barApps !== false
                                                onToggled: v => Settings.barApps = v
                                            }
                                        }
                                        SettingsRow {
                                            enabled: Settings.barApps !== false
                                            opacity: enabled ? 1 : 0.5
                                            label: "Które okna"
                                            description: "Bieżący obszar roboczy, cały monitor albo wszystkie"
                                            SegmentedControl {
                                                anchors.verticalCenter: parent.verticalCenter
                                                model: ["Pulpit", "Monitor", "Wszystkie"]
                                                currentIndex: Settings.barAppsScope === "all" ? 2 : Settings.barAppsScope === "monitor" ? 1 : 0
                                                onSelected: i => Settings.barAppsScope = ["workspace", "monitor", "all"][i]
                                            }
                                        }
                                        SettingsRow {
                                            enabled: Settings.barApps !== false
                                            opacity: enabled ? 1 : 0.5
                                            label: "Grupuj okna aplikacji"
                                            description: "Jedna ikona na aplikację z licznikiem okien"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.barAppsGroup !== false
                                                onToggled: v => Settings.barAppsGroup = v
                                            }
                                        }
                                    }

                                    SectionReset {
                                        note: "Styl, położenie, sekundy, obszary robocze i aplikacje na pasku."
                                        onConfirmed: Settings.reset(root.sectionKeys.bar)
                                    }
                                }

                                // ════════════════════════ Pulpit ════════════════════════
                                ColumnLayout {
                                    visible: root.sectionIndex === 2
                                    Layout.fillWidth: true
                                    spacing: Theme.px(22)

                                    SettingsGroup {
                                        title: "Dock"
                                        SettingsRow {
                                            label: "Dock"
                                            description: "Przypięte i uruchomione aplikacje na dole ekranu; domyślnie wyłączony (SUPER + SHIFT + D)"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.dockEnabled === true
                                                onToggled: v => Settings.dockEnabled = v
                                            }
                                        }
                                        SettingsRow {
                                            enabled: Settings.dockEnabled === true
                                            opacity: enabled ? 1 : 0.5
                                            label: "Automatyczne ukrywanie"
                                            description: "Chowa się i wraca po dotknięciu dolnej krawędzi; wyłączony – rezerwuje miejsce"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.dockAutoHide !== false
                                                onToggled: v => Settings.dockAutoHide = v
                                            }
                                        }
                                    }

                                    SettingsGroup {
                                        title: "Widżety pulpitu"
                                        footer: "Zegary, statystyki systemu, wizualizer, pogoda, kalendarz, karteczki i GitHub. "
                                              + "Edycja: SUPER + CTRL + E, przycisk na pustym pulpicie albo prawy klik na pulpicie."
                                        SettingsRow {
                                            label: "Widżety pulpitu"
                                            description: {
                                                const n = Settings.widgets.length;
                                                return n === 0 ? "Brak widżetów"
                                                     : n + " " + (n === 1 ? "widżet" : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) ? "widżety" : "widżetów")
                                                       + " · przeciągnij, zmień rozmiar i opcje w edycji pulpitu";
                                            }
                                            PillButton {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "Dostosuj pulpit"
                                                icon: 0xF03EB // pencil
                                                variant: "accent"
                                                onClicked: ShellState.toggleDesktopEdit()
                                            }
                                        }
                                        SettingsRow {
                                            label: "Przycisk „Dostosuj pulpit”"
                                            description: "Pokazuje się na dole, gdy na obszarze roboczym nie ma okien"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.desktopEditButton !== false
                                                onToggled: v => Settings.desktopEditButton = v
                                            }
                                        }
                                        SettingsRow {
                                            visible: Settings.widgets.some(w => w.type === "github")
                                            label: "Użytkownik GitHuba"
                                            description: "Dla widżetu „GitHub”"
                                            SettingsField {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: Settings.githubUser ?? ""
                                                placeholder: "login"
                                                escapeTarget: keyRoot
                                                onAccepted: v => Settings.githubUser = v
                                            }
                                        }
                                    }

                                    // ── Wydajność (services/Performance.qml, perf.js)
                                    SettingsGroup {
                                        title: "Wydajność"
                                        footer: "Oszczędny: bez animacji sprężynowych, paralaksy i obracania płyty, panele prawie "
                                              + "nieprzezroczyste i bez cieni, wizualizer 30 kl./s, statystyki co 5 s, mniejsze miniatury tapet. "
                                              + "Okna (te w ogóle nieotwarte) nie zajmują pamięci w żadnym trybie."
                                        SettingsRow {
                                            label: "Tryb wydajności"
                                            description: {
                                                const now = Performance.low ? "teraz: oszczędny" : "teraz: pełny";
                                                if (Performance.mode === "auto")
                                                    return "„Auto” – oszczędny na baterii, pełny na zasilaczu (" + now
                                                         + (Performance.onBattery ? ", na baterii)" : ")");
                                                return Performance.mode === "low" ? "Zawsze oszczędny – mniej CPU, GPU i pamięci"
                                                                                  : "Zawsze pełny wygląd i animacje";
                                            }
                                            SegmentedControl {
                                                id: perfSeg
                                                anchors.verticalCenter: parent.verticalCenter
                                                readonly property var keys: ["auto", "balanced", "low"]
                                                model: ["Auto", "Pełny", "Oszczędny"]
                                                currentIndex: Math.max(0, perfSeg.keys.indexOf(Performance.mode))
                                                onSelected: i => Settings.performanceMode = perfSeg.keys[i]
                                            }
                                        }
                                        SettingsRow {
                                            label: "Oszczędzaj efekty Hyprlanda"
                                            description: "Gdy tryb oszczędny działa: 1 przebieg rozmycia i bez cieni okien "
                                                       + "(plik luashell-settings, jak w sekcji Okna); wyłączone – Twoja konfiguracja"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.hyprEcoManaged === true
                                                onToggled: v => Settings.hyprEcoManaged = v
                                            }
                                        }
                                    }

                                    // ── O programie
                                    SettingsGroup {
                                        title: "O programie"
                                        Item {
                                            Layout.fillWidth: true
                                            implicitHeight: aboutLogo.implicitHeight + Theme.px(32)
                                            Logo {
                                                id: aboutLogo
                                                anchors.centerIn: parent
                                                size: Theme.px(56)
                                            }
                                        }
                                        SettingsRow {
                                            label: Theme.shellName
                                            description: "Wersja " + (Welcome.version || "?") + " · powłoka Quickshell dla Hyprlanda"
                                            PillButton {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "Pokaż powitanie ponownie"
                                                icon: 0xF1821 // hand-wave
                                                onClicked: ShellState.showWelcome()
                                            }
                                        }
                                    }

                                    SectionReset {
                                        note: "Dock, widżety (wraca domyślny zestaw: zegar, przegląd systemu, wizualizer) i tryb wydajności."
                                        onConfirmed: Settings.reset(root.sectionKeys.desktop)
                                    }
                                }

                                // ════════════════════════ Usługi ════════════════════════
                                ColumnLayout {
                                    visible: root.sectionIndex === 3
                                    Layout.fillWidth: true
                                    spacing: Theme.px(22)

                                    SettingsGroup {
                                        title: "Pogoda"
                                        footer: "Open-Meteo, bez klucza API. Bez miasta lokalizacja jest przybliżana z publicznego adresu IP."
                                        SettingsRow {
                                            label: "Pogoda na pasku"
                                            description: "Chip na wyspie i karta pogody (SUPER + ALT + W)"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.weatherEnabled !== false
                                                onToggled: v => Settings.weatherEnabled = v
                                            }
                                        }
                                        SettingsRow {
                                            enabled: Settings.weatherEnabled !== false
                                            opacity: enabled ? 1 : 0.5
                                            label: "Miasto"
                                            SettingsField {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: Settings.weatherCity ?? ""
                                                placeholder: "automatycznie (z adresu IP)"
                                                icon: 0xF034E // map-marker
                                                escapeTarget: keyRoot
                                                onAccepted: v => Settings.weatherCity = v
                                            }
                                        }
                                        SettingsRow {
                                            enabled: Settings.weatherEnabled !== false
                                            opacity: enabled ? 1 : 0.5
                                            label: "Jednostki"
                                            SegmentedControl {
                                                anchors.verticalCenter: parent.verticalCenter
                                                model: ["°C, km/h", "°F, mph"]
                                                currentIndex: Settings.weatherUnits === "imperial" ? 1 : 0
                                                onSelected: i => Settings.weatherUnits = i === 1 ? "imperial" : "metric"
                                            }
                                        }
                                    }

                                    SettingsGroup {
                                        title: "Multimedia"
                                        SettingsRow {
                                            label: "Teksty piosenek"
                                            description: "Z LRCLIB – wysyła wykonawcę i tytuł odtwarzanego utworu"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.lyricsEnabled !== false
                                                onToggled: v => Settings.lyricsEnabled = v
                                            }
                                        }
                                        SettingsRow {
                                            label: "Wizualizer"
                                            description: "Widmo dźwięku w panelu multimediów (wymaga programu cava)"
                                            Toggle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                checked: Settings.visualizerEnabled !== false
                                                onToggled: v => Settings.visualizerEnabled = v
                                            }
                                        }
                                    }

                                    SectionReset {
                                        note: "Pogoda, teksty piosenek i wizualizer."
                                        onConfirmed: Settings.reset(root.sectionKeys.services)
                                    }
                                }

                                // ════════════════════════ Okna ════════════════════════
                                // The two biggest pages exist only while shown (the others are
                                // small and kept, so switching back to them is instant).
                                Loader {
                                    active: root.sections[root.sectionIndex].id === "windows"
                                    visible: active
                                    Layout.fillWidth: true
                                    sourceComponent: WindowsPage {
                                        escapeTarget: keyRoot
                                        onResetRequested: Settings.reset(root.sectionKeys.windows)
                                    }
                                }

                                // ════════════════════════ Terminal ════════════════════════
                                Loader {
                                    active: root.sections[root.sectionIndex].id === "terminal"
                                    visible: active
                                    Layout.fillWidth: true
                                    sourceComponent: TerminalPage {
                                        escapeTarget: keyRoot
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // "Przywróć domyślne" at the end of a section: what it resets on the left, the button
    // (with its inline confirm step) on the right.
    component SectionReset: RowLayout {
        id: sr
        property string note: ""
        signal confirmed()
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(14)
        spacing: Theme.px(12)
        Text {
            Layout.fillWidth: true
            text: sr.note
            color: Theme.fgDim
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
        ResetButton {
            onConfirmed: sr.confirmed()
        }
    }

    // Font row: current family (set in itself) + chevron; expands an inline FontPicker.
    component FontRow: SettingsRow {
        id: fr
        property string current: ""
        property string family: ""
        property string defaultFamily: ""
        property string preferred: ""
        property string sample: "Zażółć gęślą jaźń 0123"
        property bool expanded: false
        // Inline components can't see this file's ids: the panel's key scope is passed in.
        property Item escapeTarget: null
        signal picked(string family)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Math.min(Theme.px(260), fontName.implicitWidth + chevron.implicitWidth + Theme.px(30))
            implicitHeight: Theme.px(30)
            radius: Theme.radiusSmall
            color: fr.expanded ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                 : fontMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
                 : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.06)
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
            Text {
                id: fontName
                anchors.left: parent.left
                anchors.leftMargin: Theme.px(12)
                anchors.right: chevron.left
                anchors.rightMargin: Theme.px(6)
                anchors.verticalCenter: parent.verticalCenter
                text: fr.family + (fr.current === "" ? " (domyślna)" : "")
                color: fr.expanded ? Theme.accent : Theme.fg
                elide: Text.ElideRight
                font.family: fr.family
                font.pixelSize: Theme.fontSize
            }
            Glyph {
                id: chevron
                anchors.right: parent.right
                anchors.rightMargin: Theme.px(10)
                anchors.verticalCenter: parent.verticalCenter
                code: 0xF0140 // chevron-down
                size: Theme.fontSize
                color: Theme.fgDim
                rotation: fr.expanded ? 180 : 0
                Behavior on rotation { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.5 } }
            }
            MouseArea {
                id: fontMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    fr.expanded = !fr.expanded;
                    if (fr.expanded) Qt.callLater(() => { if (pickerLoader.item) pickerLoader.item.focusSearch(); });
                }
            }
        }

        below: Loader {
            id: pickerLoader
            Layout.fillWidth: true
            active: fr.expanded
            visible: fr.expanded
            sourceComponent: FontPicker {
                current: fr.current
                defaultFamily: fr.defaultFamily
                preferred: fr.preferred
                sample: fr.sample
                escapeTarget: fr.escapeTarget
                onPicked: f => fr.picked(f)
            }
        }
    }
}
