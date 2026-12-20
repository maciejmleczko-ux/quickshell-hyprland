import QtQuick
import "../../common"

// Glyph tile in the dock (the app grid / launcher button). Same magnification, press
// feedback and tooltip as DockItem.
Item {
    id: root

    property real baseSize: 44
    property real pointerX: -1
    property real restCenter: 0
    property real magnify: 0.42
    property string glyph: ""
    property string label: ""
    property bool dockShown: true
    signal clicked()

    readonly property real influence: {
        if (root.pointerX < 0 || Theme.reduceMotion) return 0;
        const d = Math.abs(root.pointerX - root.restCenter) / (root.baseSize * 2.6);
        return d >= 1 ? 0 : Math.cos(d * Math.PI / 2);
    }
    property real size: root.baseSize * (1 + root.magnify * root.influence)
    Behavior on size { enabled: !Theme.reduceMotion; SpringAnimation { spring: 6.5; damping: 0.42; epsilon: 0.1 } }

    implicitWidth: Math.round(root.size)
    implicitHeight: root.baseSize

    Rectangle {
        width: Math.round(root.size)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        radius: Math.round(width * 0.28)
        transformOrigin: Item.Bottom
        scale: mouse.pressed ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Theme.surfaceHi, 1.15) }
            GradientStop { position: 1; color: Theme.surface }
        }
        border.width: 1
        border.color: Theme.glassEdge

        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: Theme.accent
            font.family: Theme.fontMono
            font.pixelSize: Math.round(parent.width * 0.5)
        }
    }

    Rectangle {
        id: tip
        readonly property bool want: mouse.containsMouse && root.dockShown && !mouse.pressed
        anchors.horizontalCenter: parent.horizontalCenter
        y: -root.size + root.baseSize - height - Theme.px(10)
        width: tipText.implicitWidth + Theme.px(18)
        height: Theme.px(26)
        radius: height / 2
        color: Theme.glassThick
        border.width: 1
        border.color: Theme.glassEdge
        opacity: tip.want ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: tip.want ? 160 : 90 } }
        Text {
            id: tipText
            anchors.centerIn: parent
            text: root.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        y: root.baseSize - root.size
        width: parent.width
        height: root.size + Theme.px(8)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
