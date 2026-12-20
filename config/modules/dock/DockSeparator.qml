import QtQuick
import "../../common"

// Thin vertical divider between dock groups.
Item {
    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: parent.height * 0.7
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
    }
}
