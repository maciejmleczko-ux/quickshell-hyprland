import QtQuick
import "../../common"

// One content "page" of the island. Laid out at its final size, centred horizontally in
// the pill (the pill clips it while it grows/shrinks), and cross-faded.
// The page sticks to the edge the island grows from: the top for a bar at the top of the
// screen, the bottom (`fromBottom`) for a bar at the bottom. `inset` skips the part of the
// pill that is hidden past the screen edge (flat bar, see IslandWindow.edgeExt).
Item {
    id: root

    property bool active: false
    property int pageWidth: 0
    property int pageHeight: 0
    property bool fromBottom: false
    property int inset: 0

    x: (parent ? parent.width - root.width : 0) / 2
    y: root.fromBottom ? (parent ? parent.height - root.inset - root.height : 0) : root.inset
    width: root.pageWidth
    height: root.pageHeight

    opacity: root.active ? 1 : 0
    visible: root.opacity > 0
    enabled: root.active
    // Fade in a little later than the old page fades out, so they don't overlap visually.
    Behavior on opacity {
        NumberAnimation {
            duration: root.active ? Theme.animMs * 1.5 : Theme.animMs * 0.6
            easing.type: Easing.OutCubic
        }
    }
}
