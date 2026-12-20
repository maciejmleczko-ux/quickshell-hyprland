import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"

// "clock-word": the time in Polish words, rounded to 5 minutes ("za dziesięć ósma"),
// the hour set larger in the accent. Cross-fades when the phrase changes.
WidgetBase {
    id: root

    property var now: new Date()
    readonly property var phrase: D.wordClock(root.now.getHours(), root.now.getMinutes())

    implicitWidth: Math.max(lead.implicitWidth, hour.implicitWidth, root.u(300)) + root.u(12)
    implicitHeight: col.implicitHeight + root.u(8)

    Timer {
        interval: 10000
        repeat: true
        running: root.live || root.preview
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: col
        x: root.u(6)
        spacing: -root.u(6)
        opacity: 1
        Text {
            id: lead
            visible: text !== ""
            text: root.phrase.lead
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: root.u(34)
            font.weight: Font.Medium
            font.letterSpacing: -0.01 * (root.u(34))
        }
        Text {
            id: hour
            text: root.phrase.hour
            color: root.accentColor
            font.family: Theme.font
            font.pixelSize: root.u(72)
            font.weight: Font.Bold
            font.letterSpacing: -0.035 * (root.u(72))
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, Theme.dark ? 0.25 : 0.06)
        }
        Behavior on opacity { NumberAnimation { duration: 260 } }
    }
    // Fade out → swap → fade in when the words change.
    property string shownKey: ""
    onPhraseChanged: {
        const k = root.phrase.lead + root.phrase.hour;
        if (root.shownKey !== "" && k !== root.shownKey && !Theme.reduceMotion) {
            col.opacity = 0.2;
            fadeBack.restart();
        }
        root.shownKey = k;
    }
    Timer { id: fadeBack; interval: 200; onTriggered: col.opacity = 1 }
}
