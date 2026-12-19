import QtQuick
import Quickshell.Hyprland
import "../../common"

// Title of the focused window, shown only on the focused monitor's bar.
Text {
    id: root

    required property HyprlandMonitor monitor

    readonly property var toplevel: Hyprland.activeToplevel

    visible: text !== ""
    text: (Hyprland.focusedMonitor === monitor && toplevel) ? toplevel.title : ""
    color: Theme.fgDim
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    maximumLineCount: 1
}
