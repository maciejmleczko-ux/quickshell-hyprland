import QtQuick
import "../../common"

// Segmented control with a sliding indicator (spring).
//   Segmented { model: ["Minutnik", "Stoper", "Pomodoro"]; currentIndex: … ; onSelected: i => … }
// `badges` (optional, same length): true shows a small accent dot (e.g. "this tool runs").
Item {
    id: root

    property var model: []
    property var badges: []
    property int currentIndex: 0
    signal selected(int index)

    implicitHeight: Theme.px(38)
    readonly property real pad: Theme.px(3)
    readonly property real segW: root.model.length > 0 ? (root.width - root.pad * 2) / root.model.length : 0

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall + Theme.px(2)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.6)
    }

    Rectangle {
        id: indicator
        y: root.pad
        height: root.height - root.pad * 2
        width: root.segW
        x: root.pad + root.currentIndex * root.segW
        radius: Theme.concentric(Theme.radiusSmall + Theme.px(2), root.pad)
        color: Theme.surfaceHi
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
    }

    Row {
        x: root.pad
        y: root.pad
        Repeater {
            model: root.model
            delegate: Item {
                id: seg
                required property var modelData
                required property int index
                width: root.segW
                height: root.height - root.pad * 2

                Text {
                    anchors.centerIn: parent
                    text: seg.modelData
                    color: seg.index === root.currentIndex ? Theme.fg : Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                    font.weight: seg.index === root.currentIndex ? Font.DemiBold : Font.Normal
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                }
                Rectangle {
                    visible: !!root.badges[seg.index]
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.px(6)
                    width: Theme.px(6); height: width; radius: width / 2
                    color: Theme.accent
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(seg.index)
                }
            }
        }
    }
}
