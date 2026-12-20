import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../services"

// Settings panel → "Okna": window rounding, opacity (all windows and per app) and dimming of
// inactive windows. Applied through services/HyprSettings.qml (generated Hyprland include).
ColumnLayout {
    id: page

    // The panel's key scope (Esc in a text field goes back there).
    property Item escapeTarget: null
    signal resetRequested()

    spacing: Theme.px(22)

    function pct(v: real): string { return Math.round(v * 100) + " %" }
    function iconFor(cls: string): string {
        const e = DesktopEntries.heuristicLookup(cls);
        return e ? (e.icon || cls) : cls;
    }
    function nameFor(cls: string): string {
        const e = DesktopEntries.heuristicLookup(cls);
        return e && e.name ? e.name : cls;
    }

    readonly property string fileHint: HyprSettings.lua
        ? "~/.config/hypr/" + Theme.shellName + "-settings.lua (wczytywany przez " + Theme.shellName + ".lua)"
        : "~/.config/hypr/" + Theme.shellName + "-settings.conf (dołączany przez " + Theme.shellName + ".conf)"

    // ── Rogi
    SettingsGroup {
        title: "Rogi"
        footer: HyprSettings.lua
            ? "Hyprland w trybie Lua: wartość trafia do " + page.fileHint + " po puszczeniu suwaka, po czym Hyprland przeładowuje konfigurację."
            : "Podgląd na żywo przez hyprctl keyword; po puszczeniu suwaka wartość trafia do " + page.fileHint + "."

        SettingsRow {
            label: "Zaokrąglenie rogów okien"
            description: Settings.windowRoundingManaged
                ? "Ustawia " + Theme.shellName + " (decoration:rounding)"
                : "Z konfiguracji Hyprlanda" + (HyprSettings.hyprRounding >= 0 ? " (" + HyprSettings.hyprRounding + " px)" : "")
                  + ". Przesuń suwak, aby " + Theme.shellName + " przejął to ustawienie."

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(roundSlider.liveValue) + " px"
                color: roundSlider.dragging ? Theme.accent : Theme.fg
                opacity: Settings.windowRoundingManaged || roundSlider.dragging ? 1 : 0.6
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.windowRoundingManaged === true
                text: "Z konfiguracji"
                onClicked: Settings.windowRoundingManaged = false
            }

            below: RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(18)
                ValueSlider {
                    id: roundSlider
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    from: 0; to: 30; stepSize: 1
                    ticks: [10]
                    value: Settings.windowRoundingManaged || HyprSettings.hyprRounding < 0
                        ? HyprSettings.rounding : HyprSettings.hyprRounding
                    onMoved: v => HyprSettings.preview(v)
                    onCommitted: v => {
                        Settings.windowRounding = Math.round(v);
                        Settings.windowRoundingManaged = true;
                    }
                }
                RoundingPreview {
                    rounding: roundSlider.liveValue
                }
            }
        }

        SettingsRow {
            label: "Zaokrąglaj też panele powłoki"
            description: "Promienie paneli, kart i przycisków rosną razem z rogami okien (przy 10 px bez zmian)"
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                checked: Settings.shellRoundingFollow === true
                onToggled: v => Settings.shellRoundingFollow = v
            }
        }
    }

    // ── Przezroczystość (wszystkie okna)
    SettingsGroup {
        title: "Przezroczystość"
        footer: "Szybkie przełączenie bieżącego okna na w pełni nieprzezroczyste: SUPER + CTRL + O."

        SettingsRow {
            label: "Przezroczystość okien"
            description: Settings.windowOpacityManaged
                ? "Ustawia " + Theme.shellName + " (decoration:active_opacity / inactive_opacity / fullscreen_opacity)"
                : "Z konfiguracji Hyprlanda"
                  + (HyprSettings.hyprActiveOpacity >= 0 ? " (" + page.pct(HyprSettings.hyprActiveOpacity) + " / " + page.pct(HyprSettings.hyprInactiveOpacity) + ")" : "")
                  + ". Przesuń suwak, aby " + Theme.shellName + " przejął to ustawienie."
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.windowOpacityManaged === true
                text: "Z konfiguracji"
                onClicked: Settings.windowOpacityManaged = false
            }

            below: RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(18)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(6)
                    LabeledSlider {
                        id: activeSlider
                        label: "Aktywne"
                        value: Settings.windowOpacityManaged || HyprSettings.hyprActiveOpacity < 0
                            ? HyprSettings.activeOpacity : HyprSettings.hyprActiveOpacity
                        onMoved: v => HyprSettings.previewOpacity(v, inactiveSlider.liveValue)
                        onCommitted: v => page.commitOpacity({ windowActiveOpacity: v })
                    }
                    LabeledSlider {
                        id: inactiveSlider
                        label: "Nieaktywne"
                        value: Settings.windowOpacityManaged || HyprSettings.hyprInactiveOpacity < 0
                            ? HyprSettings.inactiveOpacity : HyprSettings.hyprInactiveOpacity
                        onMoved: v => HyprSettings.previewOpacity(activeSlider.liveValue, v)
                        onCommitted: v => page.commitOpacity({ windowInactiveOpacity: v })
                    }
                    LabeledSlider {
                        id: fullscreenSlider
                        label: "Pełny ekran"
                        value: HyprSettings.fullscreenOpacity
                        onCommitted: v => page.commitOpacity({ windowFullscreenOpacity: v })
                    }
                }
                OpacityPreview {
                    Layout.alignment: Qt.AlignVCenter
                    active: activeSlider.liveValue
                    inactive: inactiveSlider.liveValue
                    dim: Settings.windowDimInactive && dimSlider.visible ? dimSlider.liveValue * 0.6 : 0
                    rounding: HyprSettings.rounding
                }
            }
        }

        SettingsRow {
            label: "Przyciemniaj nieaktywne okna"
            description: Settings.windowDimManaged
                ? "decoration:dim_inactive – okna bez fokusu są przyciemnione"
                : "Z konfiguracji Hyprlanda. Włącz lub wyłącz, aby " + Theme.shellName + " przejął to ustawienie."
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Settings.windowDimManaged === true
                text: "Z konfiguracji"
                onClicked: Settings.windowDimManaged = false
            }
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                checked: Settings.windowDimManaged === true && Settings.windowDimInactive === true
                onToggled: v => {
                    Settings.windowDimInactive = v;
                    Settings.windowDimManaged = true;
                }
            }
            below: LabeledSlider {
                id: dimSlider
                visible: Settings.windowDimManaged === true && Settings.windowDimInactive === true
                label: "Siła"
                from: 0; to: 0.8
                value: HyprSettings.dimStrength
                onMoved: v => HyprSettings.previewDim(true, v)
                onCommitted: v => Settings.windowDimStrength = Math.round(v * 100) / 100
            }
        }
    }

    // ── Przezroczystość aplikacji (reguły okien)
    SettingsGroup {
        title: "Przezroczystość aplikacji"
        footer: "Reguły okien Hyprlanda (" + (HyprSettings.lua ? "hl.window_rule" : HyprSettings.newRuleSyntax ? "windowrule = match:class …" : "windowrulev2")
              + ") w " + page.fileHint + ". Wartości są bezwzględne – nie mnożą się z ustawieniem dla wszystkich okien."

        Repeater {
            model: HyprSettings.appRules
            delegate: SettingsRow {
                id: ruleRow
                required property var modelData
                readonly property string cls: ruleRow.modelData.class
                label: page.nameFor(ruleRow.cls)
                description: ruleRow.cls + " · " + page.pct(ruleRow.modelData.active) + " / " + page.pct(ruleRow.modelData.inactive)

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.px(6)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Pełny ekran 100 %"
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        checked: ruleRow.modelData.opaqueFullscreen
                        onToggled: v => HyprSettings.setAppRule({ class: ruleRow.cls, opaqueFullscreen: v })
                    }
                }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    code: 0xF0A7A // trash-can-outline
                    danger: true
                    onClicked: HyprSettings.removeAppRule(ruleRow.cls)
                }

                below: RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(14)
                    AppIcon {
                        Layout.alignment: Qt.AlignVCenter
                        icon: page.iconFor(ruleRow.cls)
                        name: ruleRow.cls
                        size: Theme.px(34)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(4)
                        LabeledSlider {
                            id: appActive
                            label: "Aktywne"
                            value: ruleRow.modelData.active
                            onMoved: v => HyprSettings.previewApp(ruleRow.cls, v, appInactive.liveValue)
                            onCommitted: v => HyprSettings.setAppRule({ class: ruleRow.cls, active: v })
                        }
                        LabeledSlider {
                            id: appInactive
                            label: "Nieaktywne"
                            value: ruleRow.modelData.inactive
                            onMoved: v => HyprSettings.previewApp(ruleRow.cls, appActive.liveValue, v)
                            onCommitted: v => HyprSettings.setAppRule({ class: ruleRow.cls, inactive: v })
                        }
                    }
                }
            }
        }

        SettingsRow {
            id: addRow
            property bool open: false
            readonly property var candidates: addRow.open
                ? HyprSettings.openClasses().filter(c => !HyprSettings.hasAppRule(c)) : []
            label: "Dodaj aplikację"
            description: HyprSettings.appRules.length === 0
                ? "Np. terminal 90 %, a przeglądarka zawsze nieprzezroczysta. Wybierz z otwartych okien albo wpisz klasę."
                : "Wybierz z otwartych okien albo wpisz klasę okna (hyprctl clients)"
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                text: addRow.open ? "Gotowe" : "Dodaj"
                icon: addRow.open ? 0xF012C : 0xF0415 // check / plus
                variant: "accent"
                onClicked: addRow.open = !addRow.open
            }

            below: [
                Flow {
                    visible: addRow.open
                    Layout.fillWidth: true
                    spacing: Theme.px(8)
                    Repeater {
                        model: addRow.candidates
                        delegate: Rectangle {
                            id: chip
                            required property string modelData
                            implicitWidth: chipRow.implicitWidth + Theme.px(20)
                            implicitHeight: Theme.px(34)
                            radius: height / 2
                            color: chipMouse.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                                           : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.06)
                            Behavior on color { ColorAnimation { duration: Theme.animMs } }
                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: Theme.px(8)
                                AppIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: page.iconFor(chip.modelData)
                                    name: chip.modelData
                                    size: Theme.px(20)
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chip.modelData
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                            }
                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: HyprSettings.setAppRule({ class: chip.modelData, active: 0.9, inactive: 0.85 })
                            }
                        }
                    }
                    Text {
                        visible: addRow.candidates.length === 0
                        text: "Brak otwartych okien bez reguły"
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                },
                SettingsField {
                    visible: addRow.open
                    placeholder: "klasa okna, np. org.gnome.Nautilus – Enter dodaje"
                    icon: 0xF05B7 // application-outline
                    escapeTarget: page.escapeTarget
                    onAccepted: v => {
                        if (v.trim() !== "") HyprSettings.setAppRule({ class: v.trim(), active: 0.9, inactive: 0.85 });
                        text = "";
                    }
                }
            ]
        }
    }

    SectionResetRow {
        note: "Rogi, przezroczystość, przyciemnianie i reguły aplikacji – Hyprland wraca do własnej konfiguracji."
        onConfirmed: page.resetRequested()
    }

    function commitOpacity(changes: var): void {
        // First change: take over all three values (from Hyprland's current ones).
        if (Settings.windowOpacityManaged !== true) {
            Settings.windowActiveOpacity = Math.round(activeSlider.value * 100) / 100;
            Settings.windowInactiveOpacity = Math.round(inactiveSlider.value * 100) / 100;
        }
        for (const k in changes) Settings[k] = Math.round(changes[k] * 100) / 100;
        Settings.windowOpacityManaged = true;
    }

    // Slider with a small label on the left and the value on the right.
    component LabeledSlider: RowLayout {
        id: ls
        property string label: ""
        property real value: 1
        property real from: 0.1
        property real to: 1
        readonly property real liveValue: sl.liveValue
        signal moved(real v)
        signal committed(real v)
        Layout.fillWidth: true
        spacing: Theme.px(10)
        Text {
            Layout.preferredWidth: Theme.px(82)
            text: ls.label
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
        ValueSlider {
            id: sl
            Layout.fillWidth: true
            from: ls.from; to: ls.to; stepSize: 0.01
            value: ls.value
            onMoved: v => ls.moved(v)
            onCommitted: v => ls.committed(v)
        }
        Text {
            Layout.preferredWidth: Theme.px(44)
            horizontalAlignment: Text.AlignRight
            text: Math.round(sl.liveValue * 100) + " %"
            color: sl.dragging ? Theme.accent : Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    component IconButton: Rectangle {
        id: ib
        property int code: 0
        property bool danger: false
        signal clicked()
        implicitWidth: Theme.px(28)
        implicitHeight: Theme.px(28)
        radius: height / 2
        readonly property color tint: ib.danger ? Theme.bad : Theme.fg
        color: Qt.rgba(ib.tint.r, ib.tint.g, ib.tint.b, ibMouse.containsMouse ? 0.16 : 0.07)
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
        Glyph {
            anchors.centerIn: parent
            code: ib.code
            size: Theme.fontSize
            color: ib.danger ? Theme.bad : Theme.fgDim
        }
        MouseArea {
            id: ibMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ib.clicked()
        }
    }

    component SectionResetRow: RowLayout {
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
}
