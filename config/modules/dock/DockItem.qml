import QtQuick
import "../../common"

// One app in the dock: original app icon (AppIcon), hover magnification, press scale,
// a name tooltip, running-window dots and a bounce while the app is starting.
//
// `app` = { id, entry (DesktopEntry | null), pinned, windows: [Toplevel], name, icon }.
// `pointerX` is the pointer's x in the same coordinates as `restCenter` (-1 = away).
Item {
    id: root

    required property var app
    property real baseSize: 44
    property real pointerX: -1
    property real restCenter: 0
    property real magnify: 0.42
    property bool dockShown: true
    signal activate()
    signal launch()
    signal menu()

    readonly property int windowCount: root.app.windows.length
    readonly property bool focused: root.app.windows.some(w => w.activated)
    readonly property bool hovered: mouse.containsMouse

    // Cosine falloff over ~2.6 icons on each side (macOS-like, but subtle).
    readonly property real influence: {
        if (root.pointerX < 0 || Theme.reduceMotion) return 0;
        const d = Math.abs(root.pointerX - root.restCenter) / (root.baseSize * 2.6);
        return d >= 1 ? 0 : Math.cos(d * Math.PI / 2);
    }
    property real size: root.baseSize * (1 + root.magnify * root.influence)
    Behavior on size { enabled: !Theme.reduceMotion; SpringAnimation { spring: 6.5; damping: 0.42; epsilon: 0.1 } }

    implicitWidth: Math.round(root.size)
    implicitHeight: root.baseSize

    // ── Launch bounce ──
    property bool launching: false
    onWindowCountChanged: if (root.windowCount > 0) root.launching = false
    Timer { id: launchTimeout; interval: 6000; onTriggered: root.launching = false }
    function startLaunch(): void { if (root.windowCount === 0) { root.launching = true; launchTimeout.restart() } }

    property real bounce: 0
    SequentialAnimation on bounce {
        running: root.launching && !Theme.reduceMotion
        loops: Animation.Infinite
        alwaysRunToEnd: true
        NumberAnimation { from: 0; to: 1; duration: 300; easing.type: Easing.OutQuad }
        NumberAnimation { from: 1; to: 0; duration: 300; easing.type: Easing.InQuad }
        PauseAnimation { duration: 120 }
    }

    // Icon grows upward from the dock's baseline. Rendered once at the magnified size and
    // scaled (no icon reloads while the size animates).
    property real press: mouse.pressed ? Theme.pressScale : 1
    Behavior on press { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
    readonly property int maxSize: Math.round(root.baseSize * (1 + root.magnify))
    AppIcon {
        id: icon
        size: root.maxSize
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(root.bounce * root.baseSize * 0.35)
        icon: root.app.icon
        name: root.app.name
        transformOrigin: Item.Bottom
        scale: (root.size / root.maxSize) * root.press
        opacity: root.launching ? 0.85 : 1
    }

    // Running dots: one per window (max 3); the focused app's first dot is a wide pill.
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Theme.px(3)
        spacing: Theme.px(3)
        Repeater {
            model: Math.min(3, root.windowCount)
            Rectangle {
                required property int index
                height: Theme.px(4)
                width: root.focused && index === 0 ? Theme.px(14) : Theme.px(4)
                radius: height / 2
                color: root.focused ? Theme.accent : Theme.fgDim
                Behavior on width { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.05 } }
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
            }
        }
    }

    // Name tooltip above the (magnified) icon.
    Rectangle {
        id: tip
        readonly property bool want: root.hovered && root.dockShown && !mouse.pressed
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
            text: root.app.name
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        // Covers the magnified icon too.
        x: 0
        y: root.baseSize - root.size
        width: parent.width
        height: root.size + Theme.px(8)
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => {
            if (e.button === Qt.RightButton) root.menu();
            else if (e.button === Qt.MiddleButton || root.windowCount === 0) { root.startLaunch(); root.launch(); }
            else root.activate();
        }
    }
}
