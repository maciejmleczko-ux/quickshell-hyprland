import QtQuick
import "../../common"

// One content "page" of the island. Laid out at its final size, centred at the
// top of the pill (the pill clips it while it grows/shrinks), and cross-faded.
Item {
    id: root

    property bool active: false
    property int pageWidth: 0
    property int pageHeight: 0

    x: (parent ? parent.width - root.width : 0) / 2
    y: 0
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
