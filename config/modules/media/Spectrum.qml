import QtQuick
import "../../common"
import "../../services"

// "Korektor" tab: vertical spectrum bars from cava (services/Cava.qml), with a faint
// reflection. Shows why it is empty when cava is missing or the visualizer is off.
Item {
    id: root

    readonly property var levels: Cava.values
    readonly property int count: Math.max(1, Cava.bars)
    readonly property bool live: Cava.available && Settings.visualizerEnabled
    readonly property real gapW: Math.max(Theme.px(3), Math.round(width / root.count * 0.28))
    readonly property real barW: Math.max(Theme.px(2), (width - root.gapW * (root.count - 1)) / root.count)
    readonly property real baseH: Math.round(height * 0.78)

    Row {
        id: bars
        visible: root.live
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        height: root.baseH
        spacing: root.gapW

        Repeater {
            model: root.count
            Item {
                required property int index
                width: root.barW
                height: bars.height
                readonly property real v: root.levels[index] ?? 0

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    // Idle: small stubs so the tab never looks broken.
                    height: Math.max(Theme.px(4), parent.v * parent.height)
                    radius: Math.min(width / 2, Theme.px(4))
                    antialiasing: true
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.accent }
                        GradientStop { position: 1; color: Qt.rgba(Theme.accentAlt.r, Theme.accentAlt.g, Theme.accentAlt.b, 0.75) }
                    }
                }

                // Reflection
                Rectangle {
                    y: parent.height + Theme.px(4)
                    width: parent.width
                    height: Math.max(Theme.px(2), parent.v * (root.height - root.baseH - Theme.px(4)))
                    radius: Math.min(width / 2, Theme.px(3))
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
        }
    }

    // Baseline
    Rectangle {
        visible: root.live
        x: bars.x
        y: root.baseH + Theme.px(1)
        width: bars.width
        height: 1
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - Theme.px(24)
        visible: !root.live
        spacing: Theme.px(6)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰺢"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontPx(28)
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: !Cava.checked ? "Sprawdzam cava…"
                : !Cava.available ? "Wizualizacja potrzebuje programu cava"
                : "Wizualizacja jest wyłączona"
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: !Cava.available ? "sudo apt install cava" : "Włącz: qs -c hyprshell ipc call settings set visualizerEnabled true"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
