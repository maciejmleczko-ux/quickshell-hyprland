import QtQuick
import Quickshell
import "../../common"
import "../../services"

// Clock in the centre of the bar: HH:MM(:SS) in the monospace font, DemiBold
// (Settings.showSeconds). `showDate` adds the date (hover, nothing playing).
Row {
    id: root

    property bool showDate: false
    // Minimal tier: never seconds.
    property bool allowSeconds: true
    readonly property bool seconds: (Settings.showSeconds ?? true) && root.allowSeconds

    spacing: Theme.gap
    implicitHeight: Theme.px(24)

    SystemClock {
        id: clock
        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, root.seconds ? "HH:mm:ss" : "HH:mm")
        color: Theme.fg
        // Monospaced: tabular figures, the clock never changes width.
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize + Theme.fontPx(1)
        font.weight: Font.DemiBold
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showDate
        text: Qt.formatDateTime(clock.date, "ddd, d MMM")
        color: Theme.fgDim
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.Medium
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
}
