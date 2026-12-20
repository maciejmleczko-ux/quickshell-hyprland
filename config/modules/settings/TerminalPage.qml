import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../services"

// Settings panel → "Terminal": colours / font / opacity / padding / cursor / tab bar of the
// default terminal (kitty; colours also for foot) and the shell prompt ("znak zachęty").
// services/Terminal.qml writes the files – only after "Zastosuj".
ColumnLayout {
    id: page

    property Item escapeTarget: null

    spacing: Theme.px(22)

    readonly property string homeDir: Quickshell.env("HOME") ?? ""
    function tilde(p: string): string { return page.homeDir !== "" && p.startsWith(page.homeDir) ? "~" + p.slice(page.homeDir.length) : p }
    readonly property bool kittyMode: Terminal.hasKitty
    readonly property string previewFont: Terminal.options.font !== "" ? Terminal.options.font : Theme.fontMono

    // ── Terminal
    SettingsGroup {
        title: "Terminal"
        footer: Terminal.hasKitty
            ? "kitty: " + page.tilde(Terminal.kittyInclude) + " dołączany na końcu kitty.conf (kopia zapasowa przy pierwszej zmianie). "
              + "Zmiany wczytują się od razu we wszystkich oknach kitty (SIGUSR1); przezroczystość tła działa po pierwszym ponownym uruchomieniu kitty."
              + (Terminal.hasFoot ? " foot: kolory w " + page.tilde(Terminal.footInclude) + " (nowe okna)." : "")
            : Terminal.hasFoot
              ? "Obsługiwany jest kitty; dla foot ustawiane są tylko kolory i przezroczystość (" + page.tilde(Terminal.footInclude) + ", nowe okna)."
              : "Obsługiwany jest kitty (kolory także foot). Zainstaluj kitty, aby zmieniać tu motyw, czcionkę i wygląd terminala."

        SettingsRow {
            label: "Domyślny terminal"
            description: !Terminal.detected ? "Wykrywanie…"
                : Terminal.installed.length === 0 ? "Nie znaleziono kitty, foot, alacritty, wezterm ani ghostty"
                : "Zainstalowane: " + Terminal.installed.join(", ")
                  + (Terminal.envTerminal !== "" ? " · $TERMINAL=" + Terminal.envTerminal : "")
            descriptionColor: Terminal.detected && !Terminal.hasKitty ? Theme.warn : Theme.fgDim
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Terminal.defaultTerminal || "—"
                color: Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize
                font.weight: Font.DemiBold
            }
        }

        SettingsRow {
            label: Settings.terminalManaged ? "Zarządzane przez " + Theme.shellName : "Wygląd terminala"
            description: Settings.terminalManaged
                ? "Zmiany poniżej zapisują się od razu. „Przywróć” usuwa dołączenie i wygenerowane pliki."
                : "Nic nie jest zapisywane przed „Zastosuj”. Zmieni: " + page.tilde(Terminal.kittyConf)
                  + (Terminal.hasFoot ? ", " + page.tilde(Terminal.footIni) : "")
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.terminalManaged === true
                text: "Przywróć"
                icon: 0xF0450 // restore
                onClicked: Terminal.restoreTerminal()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.terminalManaged !== true
                enabled: Terminal.hasKitty || Terminal.hasFoot
                text: "Zastosuj"
                icon: 0xF012C // check
                variant: "accent"
                onClicked: Terminal.applyTerminal()
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: preview.implicitHeight + Theme.px(20)
            TerminalPreview {
                id: preview
                x: Theme.px(10); y: Theme.px(10)
                width: parent.width - Theme.px(20)
                palette: Terminal.palette
                promptHtml: Terminal.previewHtml(false, true)
                promptHtmlError: Terminal.previewHtml(true, true)
                fontFamily: page.previewFont
                fontSize: fontSizeSlider.liveValue
                bgOpacity: opacitySlider.liveValue
                padding: paddingSlider.liveValue
                tabBar: Terminal.options.tabBar
                cursor: Terminal.options.cursor
                cursorBlink: Terminal.options.cursorBlink
            }
        }
    }

    // ── Znak zachęty
    SettingsGroup {
        title: "Znak zachęty"
        footer: Terminal.engine === "starship"
            ? "starship jest zainstalowany: fragment uruchamia „starship init” z wygenerowanym " + page.tilde(Terminal.promptDir) + "/starship.toml "
              + "(STARSHIP_CONFIG) – Twój ~/.config/starship.toml zostaje bez zmian."
            : "Bez starshipa: wygenerowany fragment dla " + Terminal.loginShell + " w " + page.tilde(Terminal.promptDir)
              + " (kolory motywu jako truecolor, gałąź przez git symbolic-ref)."

        Repeater {
            model: Terminal.presets
            delegate: Rectangle {
                id: presetRow
                required property var modelData
                required property int index
                readonly property bool selected: Terminal.promptOpts.preset === presetRow.modelData.id
                Layout.fillWidth: true
                implicitHeight: presetCol.implicitHeight + Theme.px(18)
                color: presetRow.selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
                     : presetMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.04) : "transparent"
                radius: presetRow.index === 0 ? Theme.radius : 0
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                Rectangle {
                    visible: presetRow.index > 0
                    x: Theme.px(14); width: parent.width - Theme.px(14); height: 1
                    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.10)
                }
                RowLayout {
                    id: presetCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.px(14)
                    anchors.rightMargin: Theme.px(14)
                    spacing: Theme.px(12)
                    Text {
                        Layout.preferredWidth: Theme.px(190)
                        text: presetRow.modelData.name
                        color: presetRow.selected ? Theme.accent : Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: presetRow.selected ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: sample.implicitHeight + Theme.px(12)
                        radius: Theme.radiusSmall
                        color: Terminal.palette.bg
                        clip: true
                        Text {
                            id: sample
                            x: Theme.px(10)
                            anchors.verticalCenter: parent.verticalCenter
                            textFormat: Text.RichText
                            text: Terminal.previewFor(presetRow.modelData.id)
                            font.family: page.previewFont
                            font.pixelSize: Theme.fontPx(12)
                        }
                    }
                    Glyph {
                        Layout.preferredWidth: Theme.px(18)
                        code: 0xF012C // check
                        size: Theme.fontSize
                        color: Theme.accent
                        opacity: presetRow.selected ? 1 : 0
                    }
                }
                MouseArea {
                    id: presetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.promptPreset = presetRow.modelData.id
                }
            }
        }
    }

    SettingsGroup {
        title: "Elementy znaku zachęty"
        SettingsRow {
            label: "Użytkownik i host"
            description: "jan@arch"
            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: Terminal.promptOpts.userHost; onToggled: v => Settings.promptUserHost = v }
        }
        SettingsRow {
            label: "Gałąź git"
            description: "Tylko w repozytorium"
            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: Terminal.promptOpts.git; onToggled: v => Settings.promptGit = v }
        }
        SettingsRow {
            label: "Kolor statusu"
            description: "Symbol na czerwono po nieudanym poleceniu"
            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: Terminal.promptOpts.status; onToggled: v => Settings.promptStatus = v }
        }
        SettingsRow {
            label: "Godzina"
            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: Terminal.promptOpts.time; onToggled: v => Settings.promptTime = v }
        }
        SettingsRow {
            label: "Ścieżka"
            SegmentedControl {
                id: pathSeg
                anchors.verticalCenter: parent.verticalCenter
                readonly property var keys: ["short", "full", "last"]
                model: ["~/skrócona", "Pełna", "Ostatni katalog"]
                currentIndex: Math.max(0, pathSeg.keys.indexOf(Terminal.promptOpts.path))
                onSelected: i => Settings.promptPath = pathSeg.keys[i]
            }
        }
        SettingsRow {
            label: "Silnik"
            description: Terminal.hasStarship ? "starship jest zainstalowany" : "starship nie jest zainstalowany – używany jest wygenerowany skrypt"
            SegmentedControl {
                id: engineSeg
                anchors.verticalCenter: parent.verticalCenter
                readonly property var keys: ["auto", "starship", "shell"]
                model: ["Auto", "Starship", "Skrypt"]
                currentIndex: Math.max(0, engineSeg.keys.indexOf(Settings.promptEngine))
                onSelected: i => Settings.promptEngine = engineSeg.keys[i]
            }
        }
        SettingsRow {
            label: Settings.promptManaged ? "Zarządzane przez " + Theme.shellName : "Zastosuj znak zachęty"
            description: (Settings.promptManaged ? "Nowe okna terminala używają wybranego stylu. " : "Nic nie jest zapisywane przed „Zastosuj”. ")
                + "Powłoka logowania: " + Terminal.loginShell + " – "
                + (Terminal.loginShell === "fish" ? "plik " : "jedna linia (z komentarzem-znacznikiem) w ") + page.tilde(Terminal.rcFile)
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.promptManaged === true
                text: "Przywróć"
                icon: 0xF0450 // restore
                onClicked: Terminal.restorePrompt()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.promptManaged !== true
                text: "Zastosuj"
                icon: 0xF012C // check
                variant: "accent"
                onClicked: Terminal.applyPrompt()
            }
        }
    }

    // ── Kolory
    SettingsGroup {
        title: "Kolory"
        footer: "16 kolorów ANSI, tło, kursor, zaznaczenie i karty są wyliczane z palety motywu. "
              + "„Jak powłoka” – kolory terminala zmieniają się razem z motywem (SUPER + T)."
        Item {
            Layout.fillWidth: true
            implicitHeight: chips.implicitHeight + Theme.px(24)
            Flow {
                id: chips
                x: Theme.px(12); y: Theme.px(12)
                width: parent.width - Theme.px(24)
                spacing: Theme.px(8)
                ThemeChip {
                    themeId: ""
                    label: "Jak powłoka"
                    colors: Theme.colors
                }
                Repeater {
                    model: ThemeService.themes
                    delegate: ThemeChip {
                        required property var modelData
                        themeId: modelData.id
                        label: modelData.name
                        colors: modelData.colors
                    }
                }
            }
        }
    }

    // ── Czcionka i okno
    SettingsGroup {
        title: "Czcionka i okno"
        enabled: page.kittyMode
        opacity: enabled ? 1 : 0.5

        SettingsRow {
            id: fontRow
            property bool expanded: false
            label: "Czcionka"
            description: "Najlepiej o stałej szerokości z ikonami Nerd Font (strzałki powerline, gałąź git)"
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: Math.min(Theme.px(260), fontName.implicitWidth + Theme.px(40))
                implicitHeight: Theme.px(30)
                radius: Theme.radiusSmall
                color: fontRow.expanded ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                     : fontMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
                     : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.06)
                Text {
                    id: fontName
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.px(12)
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(28)
                    anchors.verticalCenter: parent.verticalCenter
                    text: Terminal.options.font !== "" ? Terminal.options.font : "Domyślna kitty"
                    color: fontRow.expanded ? Theme.accent : Theme.fg
                    elide: Text.ElideRight
                    font.family: page.previewFont
                    font.pixelSize: Theme.fontSize
                }
                Glyph {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(10)
                    anchors.verticalCenter: parent.verticalCenter
                    code: 0xF0140 // chevron-down
                    size: Theme.fontSize
                    color: Theme.fgDim
                    rotation: fontRow.expanded ? 180 : 0
                }
                MouseArea {
                    id: fontMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: fontRow.expanded = !fontRow.expanded
                }
            }
            below: Loader {
                Layout.fillWidth: true
                active: fontRow.expanded
                visible: fontRow.expanded
                sourceComponent: FontPicker {
                    current: Settings.terminalFont ?? ""
                    defaultFamily: "Domyślna kitty"
                    preferred: "Mono"
                    sample: "~/src ❯ ls -la  \ue0a0 main"
                    escapeTarget: page.escapeTarget
                    onPicked: f => Settings.terminalFont = f
                }
            }
        }

        SettingsRow {
            label: "Rozmiar czcionki"
            ValueText { anchors.verticalCenter: parent.verticalCenter; slider: fontSizeSlider; suffix: " pt"; decimals: 1 }
            ValueSlider {
                id: fontSizeSlider
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.px(200)
                from: 7; to: 20; stepSize: 0.5
                ticks: [11]
                value: Terminal.options.fontSize
                onCommitted: v => Settings.terminalFontSize = v
            }
        }
        SettingsRow {
            label: "Przezroczystość tła"
            description: "background_opacity – rozmycie pod kitty daje Hyprland (decoration:blur)"
            ValueText { anchors.verticalCenter: parent.verticalCenter; slider: opacitySlider; percent: true }
            ValueSlider {
                id: opacitySlider
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.px(200)
                from: 0.3; to: 1; stepSize: 0.01
                ticks: [0.9]
                value: Terminal.options.opacity
                onCommitted: v => Settings.terminalOpacity = Math.round(v * 100) / 100
            }
        }
        SettingsRow {
            label: "Margines wewnętrzny"
            description: "window_padding_width"
            ValueText { anchors.verticalCenter: parent.verticalCenter; slider: paddingSlider; suffix: " px" }
            ValueSlider {
                id: paddingSlider
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.px(200)
                from: 0; to: 30; stepSize: 1
                value: Terminal.options.padding
                onCommitted: v => Settings.terminalPadding = Math.round(v)
            }
        }
        SettingsRow {
            label: "Kursor"
            SegmentedControl {
                id: cursorSeg
                anchors.verticalCenter: parent.verticalCenter
                readonly property var keys: ["block", "beam", "underline"]
                model: ["Blok", "Belka", "Podkreślenie"]
                currentIndex: Math.max(0, cursorSeg.keys.indexOf(Terminal.options.cursor))
                onSelected: i => Settings.terminalCursor = cursorSeg.keys[i]
            }
        }
        SettingsRow {
            label: "Miganie kursora"
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                checked: Terminal.options.cursorBlink
                onToggled: v => Settings.terminalCursorBlink = v
            }
        }
        SettingsRow {
            label: "Pasek kart"
            description: "tab_bar_style – widoczny, gdy otwarte są co najmniej dwie karty"
            SegmentedControl {
                id: tabSeg
                anchors.verticalCenter: parent.verticalCenter
                readonly property var keys: ["powerline", "slant", "separator", "hidden"]
                model: ["Powerline", "Skos", "Separator", "Ukryty"]
                currentIndex: Math.max(0, tabSeg.keys.indexOf(Terminal.options.tabBar))
                onSelected: i => Settings.terminalTabBar = tabSeg.keys[i]
            }
        }
    }

    Text {
        visible: Terminal.lastError !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(14)
        text: "Błąd zapisu: " + Terminal.lastError
        color: Theme.bad
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
    }

    // Value label next to a slider.
    component ValueText: Text {
        property ValueSlider slider: null
        property string suffix: ""
        property bool percent: false
        property int decimals: 0
        text: !slider ? "" : percent ? Math.round(slider.liveValue * 100) + " %"
            : (decimals > 0 ? slider.liveValue.toFixed(decimals) : Math.round(slider.liveValue)) + suffix
        color: slider && slider.dragging ? Theme.accent : Theme.fg
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
    }

    // Theme swatch chip: four colour dots + name; selected = accent ring.
    component ThemeChip: Rectangle {
        id: chip
        property string themeId: ""
        property string label: ""
        property var colors: ({})
        readonly property bool selected: String(Settings.terminalTheme ?? "") === chip.themeId
        implicitWidth: chipRow.implicitWidth + Theme.px(20)
        implicitHeight: Theme.px(32)
        radius: height / 2
        color: chip.selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
             : chipMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)
             : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.06 : 0.05)
        border.width: chip.selected ? 2 : 0
        border.color: Theme.accent
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: Theme.px(8)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: -Theme.px(4)
                Repeater {
                    model: [chip.colors.bg, chip.colors.accent, chip.colors.good, chip.colors.bad]
                    delegate: Rectangle {
                        required property var modelData
                        width: Theme.px(14); height: width; radius: width / 2
                        color: modelData ?? "transparent"
                        border.width: 1
                        border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.25)
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: chip.selected ? Theme.accent : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.weight: chip.selected ? Font.DemiBold : Font.Normal
            }
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Settings.terminalTheme = chip.themeId
        }
    }
}
