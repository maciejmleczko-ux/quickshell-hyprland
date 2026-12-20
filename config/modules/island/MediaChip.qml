import QtQuick
import "../../common"
import "../../services"

// Tiny "now playing" chip next to the clock (floating island style): round album art +
// equaliser bars.
// Only visible while something is actually playing.
Row {
    id: root

    // Run the equaliser animation (off while the bar row is faded out).
    property bool animate: true
    // Minimal tier (very narrow screens): just the round album-art dot, no equaliser.
    property bool compact: false

    visible: Media.playing
    spacing: 6

    AlbumArt {
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.barHeight - 14
        height: width
        radius: width / 2
        source: Media.artUrl
        glyphSize: Theme.fontSizeSmall - 2
    }
    EqBars {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.compact
        playing: root.visible && root.animate && !root.compact
        maxHeight: 12
    }
}
