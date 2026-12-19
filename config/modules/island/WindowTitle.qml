import QtQuick
import Quickshell.Hyprland
import "../../common"

// Title of the focused window, shown only on the focused monitor's island.
// The island sets `maxWidth` from the free space; below `minWidth` it hides.
Text {
    id: root

    required property HyprlandMonitor monitor
    property real maxWidth: 260
    property real minWidth: 56
    // BarRow turns the title off on narrow screens (compact / minimal tier).
    property bool allowed: true

    readonly property var toplevel: Hyprland.activeToplevel

    visible: root.allowed && text !== "" && root.maxWidth >= root.minWidth
    width: Math.max(0, Math.min(implicitWidth, root.maxWidth))
    text: (Hyprland.focusedMonitor === monitor && toplevel) ? toplevel.title : ""
    color: Theme.fgDim
    font.family: Theme.font
    font.pixelSize: Theme.fontSizeSmall + 1
    elide: Text.ElideRight
    maximumLineCount: 1
    textFormat: Text.PlainText

    Behavior on color { ColorAnimation { duration: Theme.animMs } }
}
