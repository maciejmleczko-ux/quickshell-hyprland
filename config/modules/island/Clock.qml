import QtQuick
import Quickshell
import "../../common"

// Clock in the middle of the island's bar row. `showDate` adds the date
// (the island sets it while the pointer is over the clock and nothing plays).
Row {
    id: root

    property bool showDate: false

    spacing: Theme.gap
    implicitHeight: Theme.barHeight - 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Theme.fg
        // Monospaced: tabular figures, the clock never changes width.
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showDate
        text: Qt.formatDateTime(clock.date, "ddd, d MMM")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall + 1
        font.weight: Font.Medium
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
}
