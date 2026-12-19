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
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.bold: true
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showDate
        text: Qt.formatDateTime(clock.date, "ddd, d MMM")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }
}
