import QtQuick
import "../../common"
import "../../services"

// Weather in the centre of the bar: glyph + "9.2°C" (compact: "9°").
// Click expands the island into the weather card.
BarButton {
    property bool compact: false

    visible: (Settings.weatherEnabled ?? true) && Weather.ok
    icon: Weather.glyph
    iconColor: Theme.accent
    label: compact ? Weather.tempShort : Weather.tempText
    labelColor: Theme.fg
}
