import QtQuick
import Quickshell
import "../../common"

// Centered clock + date.
Row {
    spacing: Theme.gap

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
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "ddd, d MMM")
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
    }
}
