import QtQuick

// Light dimming layer behind modal surfaces (Theme.scrimColor); click closes the overlay.
// Fades with the surface (`shown`).
Rectangle {
    id: root

    property bool shown: true
    signal dismissed()

    anchors.fill: parent
    color: Theme.scrimColor
    opacity: root.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.shown ? Theme.fadeInMs : Theme.fadeOutMs; easing.type: Easing.OutCubic } }

    MouseArea {
        anchors.fill: parent
        enabled: root.shown
        onClicked: root.dismissed()
    }
}
