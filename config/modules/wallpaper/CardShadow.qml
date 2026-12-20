import QtQuick
import QtQuick.Effects

// Soft shadow under a carousel card. Loaded through a Loader by CarouselCard.qml:
// RectangularShadow needs Qt ≥ 6.9 (QtQuick.Effects); without it the card has no shadow.
RectangularShadow {
    blur: 28
    offset.y: 14
    spread: -4
    color: Qt.rgba(0, 0, 0, 0.55)
    cached: true
}
