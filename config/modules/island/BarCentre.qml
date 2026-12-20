import QtQuick
import "../../common"
import "../../services"

// Centre of the bar – the part that morphs like a Dynamic Island:
//   clock · [media chip, floating style only] · [running timer] · [weather]
// Hovering the clock (+ media chip) with a player expands the media card (IslandWindow,
// hover intent), a click on it expands it at once; a click on the weather opens the
// weather card; a click on the timer opens the sidebar tool.
Row {
    id: root

    property int tier: 3
    // Floating island: the old "now playing" chip sits next to the clock.
    property bool showMediaChip: false
    property bool zoneHovered: false
    property bool live: true

    signal zoneClicked()
    signal weatherClicked()

    spacing: Theme.px(8)

    // x in this item's coordinates → over the clock / media chip?
    function inZone(px: real): bool {
        const g = Theme.px(4);
        if (px >= clock.x - g && px <= clock.x + clock.width + g) return true;
        return chip.visible && px >= chip.x - g && px <= chip.x + chip.width + g;
    }

    Clock {
        id: clock
        anchors.verticalCenter: parent.verticalCenter
        allowSeconds: root.tier >= 1
        showDate: root.zoneHovered && !Media.hasPlayer && root.tier >= 2

        // Handlers, not a MouseArea: Clock is a Row (no anchors on its children).
        TapHandler {
            enabled: Media.hasPlayer
            onTapped: root.zoneClicked()
        }
        HoverHandler {
            cursorShape: Media.hasPlayer ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }
    MediaChip {
        id: chip
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showMediaChip && Media.playing
        animate: root.live
        compact: root.tier === 0

        TapHandler { onTapped: root.zoneClicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    TimerChip {
        anchors.verticalCenter: parent.verticalCenter
        labelVisible: root.tier >= 1
    }
    WeatherChip {
        anchors.verticalCenter: parent.verticalCenter
        visible: (Settings.weatherEnabled ?? true) && Weather.ok && root.tier >= 1
        compact: root.tier <= 1
        onClicked: root.weatherClicked()
    }
}
