import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../services"
import "../settings" as S
import "desktop.js" as D

// Options popover of one widget in the desktop editor: rows from the type's schema
// (desktop.js TYPES[].schema – switch, choice, text, multi-line text, city list, colour),
// then size, monitor (with more than one) and remove. Every change is saved at once.
GlassPanel {
    id: pop

    property Item host: null
    property string wid: ""
    property Item escapeTarget: null
    signal closeRequested()

    readonly property var w: pop.host && pop.wid !== "" ? (pop.host.byId[pop.wid] ?? null) : null
    readonly property var info: pop.w ? D.typeInfo(pop.w.type) : null
    readonly property var schema: pop.info ? pop.info.schema : []

    function setOpt(key: string, value: var): void {
        const o = {};
        o[key] = value;
        pop.host.save(pop.wid, { options: o });
    }
    function optVal(key: string): var { return pop.w?.options?.[key] }

    motion: true
    width: Theme.px(340)
    height: col.implicitHeight + Theme.px(28)
    radius: Theme.radiusLarge
    shadowBlur: Theme.px(36)

    MouseArea { anchors.fill: parent } // keep clicks inside

    ColumnLayout {
        id: col
        x: Theme.px(16)
        y: Theme.px(14)
        width: parent.width - Theme.px(32)
        spacing: Theme.px(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(8)
            Glyph { code: pop.info?.icon ?? 0; size: Theme.fontSizeLarge; color: Theme.accent }
            Text {
                Layout.fillWidth: true
                text: pop.info?.name ?? ""
                color: Theme.fg
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
            }
            ActionButton {
                size: Theme.px(28)
                variant: "ghost"
                code: 0xF0156
                onClicked: pop.closeRequested()
            }
        }

        Repeater {
            model: pop.schema
            delegate: ColumnLayout {
                id: row
                required property var modelData
                readonly property var val: pop.optVal(row.modelData.key)
                Layout.fillWidth: true
                spacing: Theme.px(6)

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.label
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    S.Toggle {
                        visible: row.modelData.kind === "bool"
                        checked: row.val === true
                        onToggled: v => pop.setOpt(row.modelData.key, v)
                    }
                    S.SegmentedControl {
                        visible: row.modelData.kind === "choice"
                        model: row.modelData.kind === "choice" ? row.modelData.choices.map(c => c[1]) : []
                        currentIndex: row.modelData.kind === "choice"
                            ? Math.max(0, row.modelData.choices.findIndex(c => c[0] === row.val)) : 0
                        onSelected: i => pop.setOpt(row.modelData.key, row.modelData.choices[i][0])
                    }
                }
                S.SettingsField {
                    visible: row.modelData.kind === "text" || row.modelData.kind === "cities"
                    Layout.fillWidth: true
                    text: row.val ?? ""
                    placeholder: row.modelData.kind === "cities" ? "Tokio +9, Nowy Jork -5" : ""
                    escapeTarget: pop.escapeTarget
                    onAccepted: v => pop.setOpt(row.modelData.key, v)
                }
                Text {
                    visible: row.modelData.kind === "cities"
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "Nazwa i przesunięcie od UTC w godzinach, po przecinku (np. Delhi +5:30). Do czterech miast."
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
                // Multi-line text (note): saved after a short pause in typing.
                Rectangle {
                    visible: row.modelData.kind === "multiline"
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(96)
                    radius: Theme.radiusSmall
                    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.06)
                    border.width: area.activeFocus ? 2 : 1
                    border.color: area.activeFocus ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6) : Theme.glassEdge
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: Theme.px(8)
                        contentHeight: area.implicitHeight
                        clip: true
                        TextEdit {
                            id: area
                            width: parent.width
                            wrapMode: TextEdit.Wrap
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.bg
                            selectByMouse: true
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            Component.onCompleted: if (row.modelData.kind === "multiline") area.text = row.val ?? ""
                            onTextChanged: if (activeFocus) saveTimer.restart()
                            Keys.onEscapePressed: event => { if (pop.escapeTarget) pop.escapeTarget.forceActiveFocus(); event.accepted = true; }
                        }
                    }
                    Timer {
                        id: saveTimer
                        interval: 500
                        onTriggered: pop.setOpt(row.modelData.key, area.text)
                    }
                }
                // Colour swatches + custom hex.
                Flow {
                    visible: row.modelData.kind === "accent"
                    Layout.fillWidth: true
                    spacing: Theme.px(8)
                    readonly property var swatches: [
                        ["accent", Theme.accent, "Akcent"], ["alt", Theme.accentAlt, "Drugi akcent"], ["good", Theme.good, ""],
                        ["warn", Theme.warn, ""], ["bad", Theme.bad, ""], ["fg", Theme.fg, ""]
                    ].concat(pop.info && pop.info.options.accent === "auto" ? [["auto", Theme.surfaceHi, "Auto"]] : [])
                    Repeater {
                        model: parent.swatches
                        Rectangle {
                            id: sw
                            required property var modelData
                            readonly property bool active: row.val === sw.modelData[0]
                            width: Theme.px(26)
                            height: width
                            radius: width / 2
                            color: sw.modelData[1]
                            border.width: sw.active ? Theme.px(3) : 1
                            border.color: sw.active ? Theme.fg : Theme.glassEdge
                            Text {
                                anchors.centerIn: parent
                                visible: sw.modelData[0] === "auto"
                                text: "A"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Bold
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pop.setOpt(row.modelData.key, sw.modelData[0])
                            }
                        }
                    }
                    S.SettingsField {
                        width: Theme.px(104)
                        icon: 0xF03D8
                        text: /^#/.test(String(row.val ?? "")) ? row.val : ""
                        placeholder: "#rrggbb"
                        escapeTarget: pop.escapeTarget
                        onAccepted: v => { if (/^#[0-9a-fA-F]{6}$/.test(v)) pop.setOpt(row.modelData.key, v); }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.glassEdge }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Rozmiar"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: Math.round(sizeSlider.liveValue * 100) + "%"
                color: sizeSlider.dragging ? Theme.accent : Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
            }
            S.ValueSlider {
                id: sizeSlider
                implicitWidth: Theme.px(150)
                from: 0.5; to: 2.5; stepSize: 0.05
                ticks: [1]
                value: pop.w?.scale ?? 1
                onCommitted: v => pop.host.save(pop.wid, { scale: v })
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: Quickshell.screens.length > 1
            Text {
                Layout.fillWidth: true
                text: "Monitor"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            S.SegmentedControl {
                model: ["Ten", "Wszystkie"]
                currentIndex: pop.w && !pop.w.screen ? 1 : 0
                onSelected: i => pop.host.save(pop.wid, { screen: i === 1 ? null : pop.host.screenName })
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(2)
            S.PillButton {
                text: "Domyślne opcje"
                icon: 0xF0450
                onClicked: pop.host.save(pop.wid, { options: JSON.parse(JSON.stringify(pop.info?.options ?? {})), scale: 1 })
            }
            Item { Layout.fillWidth: true }
            S.PillButton {
                text: "Usuń"
                icon: 0xF0A7A
                variant: "danger"
                onClicked: {
                    pop.host.removeWidget(pop.wid);
                    pop.closeRequested();
                }
            }
        }
    }
}
