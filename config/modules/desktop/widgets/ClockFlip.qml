import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"

// "clock-flip": split-flap digits. On every change the upper flap of the old digit folds
// down and the lower flap of the new one lands (two 3D rotations about the hinge).
WidgetBase {
    id: root

    property var now: new Date()
    readonly property bool h24: root.opt("h24", true) !== false
    readonly property bool secs: root.opt("seconds", false) === true
    readonly property string text: {
        const s = D.hm(root.now.getHours(), root.now.getMinutes(), root.h24).replace(":", "");
        const pad = s.length < 4 ? " " + s : s;
        return pad + (root.secs ? (root.now.getSeconds() < 10 ? "0" : "") + root.now.getSeconds() : "");
    }

    readonly property real cardW: root.u(68)
    readonly property real cardH: root.u(100)

    implicitWidth: row.implicitWidth
    implicitHeight: root.cardH

    Timer {
        interval: 1000
        repeat: true
        running: root.live || root.preview
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Row {
        id: row
        spacing: root.u(6)
        FlipDigit { value: root.text.charAt(0) }
        FlipDigit { value: root.text.charAt(1) }
        Colon {}
        FlipDigit { value: root.text.charAt(2) }
        FlipDigit { value: root.text.charAt(3) }
        Colon { visible: root.secs }
        FlipDigit { visible: root.secs; value: root.text.charAt(4); small: true }
        FlipDigit { visible: root.secs; value: root.text.charAt(5); small: true }
    }

    component Colon: Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.u(18)
        Repeater {
            model: 2
            Rectangle { width: root.u(9); height: width; radius: width / 2; color: root.accentColor }
        }
    }

    component Half: Item {
        id: half
        property string digit: ""
        property bool lower: false
        property real w: root.cardW
        property real h: root.cardH
        width: half.w
        height: half.h / 2
        y: half.lower ? half.h / 2 : 0
        clip: true
        Rectangle {
            width: half.w
            height: half.h
            y: half.lower ? -half.h / 2 : 0
            radius: root.u(12)
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.92)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.95), 1.08) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.95) }
            }
            Text {
                anchors.centerIn: parent
                text: half.digit
                color: Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: half.h * 0.78
                font.weight: Font.Bold
            }
        }
    }

    component FlipDigit: Item {
        id: fd
        property string value: ""
        property bool small: false
        property string prev: ""
        property real angle: 0      // 0..180: 0–90 upper flap falls, 90–180 lower flap lands
        readonly property real w: fd.small ? root.cardW * 0.62 : root.cardW
        readonly property real h: fd.small ? root.cardH * 0.62 : root.cardH
        width: fd.w
        height: root.cardH

        onValueChanged: {
            if (fd.prev === "" || Theme.reduceMotion || root.preview) { fd.prev = fd.value; return; }
            flip.restart();
        }
        Component.onCompleted: fd.prev = fd.value

        SequentialAnimation {
            id: flip
            NumberAnimation { target: fd; property: "angle"; from: 0; to: 90; duration: 170; easing.type: Easing.InQuad }
            NumberAnimation { target: fd; property: "angle"; from: 90; to: 180; duration: 230; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            ScriptAction { script: { fd.prev = fd.value; fd.angle = 0; } }
        }

        Item {
            width: fd.w
            height: fd.h
            anchors.verticalCenter: parent.verticalCenter
            // Static: new upper half, old lower half (until the lower flap lands).
            Half { digit: fd.value; w: fd.w; h: fd.h }
            Half { digit: fd.angle > 0 ? fd.prev : fd.value; lower: true; w: fd.w; h: fd.h }
            // Falling upper flap (old digit).
            Half {
                visible: fd.angle > 0 && fd.angle < 90
                digit: fd.prev
                w: fd.w; h: fd.h
                transform: Rotation { origin.x: fd.w / 2; origin.y: fd.h / 2; axis { x: 1; y: 0; z: 0 } angle: -fd.angle }
            }
            // Landing lower flap (new digit).
            Half {
                visible: fd.angle >= 90
                digit: fd.value
                lower: true
                w: fd.w; h: fd.h
                transform: Rotation { origin.x: fd.w / 2; origin.y: 0; axis { x: 1; y: 0; z: 0 } angle: 180 - fd.angle }
            }
            // Hinge line
            Rectangle {
                y: fd.h / 2 - height / 2
                width: fd.w
                height: Math.max(1, root.u(1.5))
                color: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.18)
            }
        }
    }
}
