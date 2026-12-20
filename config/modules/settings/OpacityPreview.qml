import QtQuick
import "../../common"

// Live preview of window opacity: a colourful backdrop (stands in for the wallpaper) with an
// inactive window behind and the active one in front. Values 0.1 … 1; `dim` darkens the
// inactive window like decoration:dim_inactive.
Rectangle {
    id: root

    property real active: 1
    property real inactive: 1
    property real dim: 0
    property real rounding: 10

    implicitWidth: Theme.px(150)
    implicitHeight: Theme.px(92)
    radius: Theme.radiusSmall + Theme.px(2)
    clip: true
    border.width: 1
    border.color: Theme.glassEdge
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Theme.accent }
        GradientStop { position: 1; color: Theme.accentAlt }
    }

    // Shapes on the backdrop, so the transparency is visible.
    Rectangle {
        x: root.width * 0.08; y: root.height * 0.52
        width: root.width * 0.34; height: width; radius: width / 2
        color: Theme.good; opacity: 0.85
    }
    Rectangle {
        x: root.width * 0.62; y: -root.height * 0.18
        width: root.width * 0.42; height: width; radius: width / 2
        color: Theme.warn; opacity: 0.8
    }

    readonly property real r: Math.min(Theme.px(root.rounding), Theme.px(16))

    component MiniWindow: Rectangle {
        id: w
        property bool focused: false
        radius: root.r
        color: Theme.bg
        border.width: Theme.px(2)
        border.color: w.focused ? Theme.accent : Theme.surfaceHi
        Column {
            x: Theme.px(9); y: Theme.px(9)
            spacing: Theme.px(4)
            Rectangle { width: w.width * 0.5; height: Theme.px(4); radius: height / 2; color: Theme.fg; opacity: 0.8 }
            Rectangle { width: w.width * 0.34; height: Theme.px(4); radius: height / 2; color: Theme.fgDim; opacity: 0.8 }
            Rectangle { width: w.width * 0.42; height: Theme.px(4); radius: height / 2; color: Theme.accent; opacity: 0.8 }
        }
        Behavior on opacity { enabled: !Theme.reduceMotion; NumberAnimation { duration: 90 } }
    }

    MiniWindow {
        x: Theme.px(12); y: Theme.px(10)
        width: root.width * 0.56; height: root.height * 0.6
        opacity: root.inactive
        Rectangle { anchors.fill: parent; radius: parent.radius; color: "black"; opacity: root.dim }
    }
    MiniWindow {
        focused: true
        x: root.width * 0.36; y: root.height * 0.32
        width: root.width * 0.56; height: root.height * 0.58
        opacity: root.active
    }
}
