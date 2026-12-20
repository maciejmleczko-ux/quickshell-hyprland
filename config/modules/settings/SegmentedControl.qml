import QtQuick
import "../../common"

// Compact segmented control (Inter labels) with an indicator that slides on a spring.
//   SegmentedControl { model: ["Wyspa", "Płaski"]; currentIndex: …; onSelected: i => … }
// All segments are as wide as the widest label.
Item {
    id: root

    property var model: []
    property int currentIndex: 0
    signal selected(int index)

    readonly property real inset: Theme.px(2)
    readonly property real segH: Theme.px(26)
    readonly property real widest: {
        let w = 0;
        for (let i = 0; i < segs.count; i++) {
            const it = segs.itemAt(i);
            if (it) w = Math.max(w, it.labelWidth);
        }
        return w;
    }
    readonly property real segW: Math.ceil(root.widest) + Theme.px(22)

    implicitWidth: root.segW * root.model.length + root.inset * 2
    implicitHeight: root.segH + root.inset * 2
    activeFocusOnTab: true

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall + root.inset
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.08 : 0.07)
        border.width: root.activeFocus ? 2 : 0
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.5)
    }

    Rectangle {
        visible: root.currentIndex >= 0
        x: root.inset + Math.max(0, root.currentIndex) * root.segW
        y: root.inset
        width: root.segW
        height: root.segH
        radius: Theme.radiusSmall
        color: Theme.dark ? Theme.surfaceHi : "#ffffff"
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: -1
            radius: parent.radius
            color: Qt.rgba(0, 0, 0, Theme.dark ? 0.25 : 0.08)
        }
    }

    Row {
        x: root.inset
        y: root.inset
        Repeater {
            id: segs
            model: root.model
            delegate: Item {
                id: seg
                required property var modelData
                required property int index
                readonly property real labelWidth: label.implicitWidth
                width: root.segW
                height: root.segH

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: seg.modelData
                    color: seg.index === root.currentIndex ? Theme.fg : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                    font.weight: seg.index === root.currentIndex ? Font.DemiBold : Font.Medium
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(seg.index)
                }
            }
        }
    }

    Keys.onLeftPressed: if (root.currentIndex > 0) root.selected(root.currentIndex - 1)
    Keys.onRightPressed: if (root.currentIndex < root.model.length - 1) root.selected(root.currentIndex + 1)
}
