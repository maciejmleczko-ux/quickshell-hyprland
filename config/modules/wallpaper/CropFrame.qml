import QtQuick
import "../../common"

// Overlay for a 16:9 wallpaper thumbnail (PreserveAspectCrop): dims what the target
// monitor will NOT show and outlines what it will. Background.qml centre-crops the
// image to the monitor's shape, so on a portrait monitor (9:16) only a narrow vertical
// strip of a landscape wallpaper is visible; on a 21:9 ultrawide the top and bottom go.
// Hidden when the monitor shows (almost) the same area as the thumbnail.
Item {
    id: root

    // Aspect ratio (w / h) of the original image; 0 = unknown (frame hidden).
    property real imageAspect: 0
    // Aspect ratio of the monitor the wallpaper is for.
    property real screenAspect: 16 / 9

    // Area of the image (in image heights, height = 1) that a centre crop to `aspect` keeps.
    function cropW(aspect: real): real { return root.imageAspect >= aspect ? aspect : root.imageAspect }
    function cropH(aspect: real): real { return root.imageAspect >= aspect ? 1 : root.imageAspect / aspect }

    // Thumbnail shape (this item's size) vs monitor shape, both centre crops of the image.
    readonly property real thumbAspect: root.height > 0 ? root.width / root.height : 16 / 9
    readonly property real fw: root.imageAspect > 0 ? Math.min(1, root.cropW(root.screenAspect) / root.cropW(root.thumbAspect)) : 1
    readonly property real fh: root.imageAspect > 0 ? Math.min(1, root.cropH(root.screenAspect) / root.cropH(root.thumbAspect)) : 1
    readonly property bool needed: root.fw < 0.97 || root.fh < 0.97

    // Visible region, centred.
    readonly property real vw: Math.round(root.width * root.fw)
    readonly property real vh: Math.round(root.height * root.fh)
    readonly property real vx: Math.round((root.width - root.vw) / 2)
    readonly property real vy: Math.round((root.height - root.vh) / 2)

    readonly property color shade: Qt.rgba(0, 0, 0, 0.55)

    // Left / right / top / bottom shades around the visible region.
    Rectangle { visible: root.needed; x: 0; y: 0; width: root.vx; height: root.height; color: root.shade }
    Rectangle { visible: root.needed; x: root.vx + root.vw; y: 0; width: root.width - x; height: root.height; color: root.shade }
    Rectangle { visible: root.needed; x: root.vx; y: 0; width: root.vw; height: root.vy; color: root.shade }
    Rectangle { visible: root.needed; x: root.vx; y: root.vy + root.vh; width: root.vw; height: root.height - y; color: root.shade }

    Rectangle {
        visible: root.needed
        x: root.vx
        y: root.vy
        width: root.vw
        height: root.vh
        color: "transparent"
        border.width: 1
        border.color: Theme.accent
        radius: 2
    }
}
