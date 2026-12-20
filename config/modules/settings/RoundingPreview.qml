import QtQuick
import "../../common"

// Live preview of the window corner radius: two overlapping mini windows (the front one
// with Hyprland's gradient active border) on a soft backdrop. `rounding` in logical px.
Rectangle {
    id: root

    property real rounding: 10

    implicitWidth: Theme.px(150)
    implicitHeight: Theme.px(92)
    radius: Theme.radiusSmall + Theme.px(2)
    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.5)
    border.width: 1
    border.color: Theme.glassEdge
    clip: true

    readonly property real r: Theme.px(root.rounding)

    // Back window (inactive border)
    Rectangle {
        x: Theme.px(14)
        y: Theme.px(12)
        width: root.width * 0.56
        height: root.height * 0.58
        radius: Math.min(root.r, height / 2)
        color: Theme.surface
        border.width: Theme.px(2)
        border.color: Qt.rgba(Theme.surfaceHi.r, Theme.surfaceHi.g, Theme.surfaceHi.b, 0.8)
        Behavior on radius { enabled: !Theme.reduceMotion; NumberAnimation { duration: 90 } }
    }

    // Front window: gradient border (accent → accentAlt) + body
    Rectangle {
        id: front
        x: root.width * 0.34
        y: root.height * 0.30
        width: root.width * 0.58
        height: root.height * 0.58
        radius: Math.min(root.r, height / 2)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.accentAlt }
        }
        Behavior on radius { enabled: !Theme.reduceMotion; NumberAnimation { duration: 90 } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: Theme.px(2)
            radius: Math.max(0, front.radius - Theme.px(2))
            color: Theme.bg
            Column {
                x: Theme.px(9)
                y: Theme.px(9)
                spacing: Theme.px(4)
                Rectangle { width: front.width * 0.5; height: Theme.px(4); radius: height / 2; color: Theme.fg; opacity: 0.8 }
                Rectangle { width: front.width * 0.32; height: Theme.px(4); radius: height / 2; color: Theme.fgDim; opacity: 0.8 }
            }
        }
    }
}
