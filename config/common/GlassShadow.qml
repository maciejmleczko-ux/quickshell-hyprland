import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects

// Large soft shadow under a glass surface, with the surface's own area cut out (knock-out),
// so the shadow does not darken the translucent glass from below.
//
// Loaded by GlassPanel through a Loader: RectangularShadow needs Qt ≥ 6.9 (QtQuick.Effects,
// package qml6-module-qtquick-effects) and OpacityMask needs Qt5Compat.GraphicalEffects
// (qml6-module-qt5compat-graphicaleffects). If either is missing this file fails to load
// and the panel simply has no shadow.
Item {
    id: root

    property real radius: 0
    property real blur: 32
    property real offsetY: 12
    property color color: "#70000000"

    readonly property real pad: Math.ceil(root.blur + Math.abs(root.offsetY))

    Item {
        id: shadowSource
        x: -root.pad
        y: -root.pad
        width: root.width + root.pad * 2
        height: root.height + root.pad * 2
        visible: false
        layer.enabled: true

        RectangularShadow {
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            blur: root.blur
            offset.y: root.offsetY
            color: root.color
            cached: true
        }
    }

    Item {
        id: hole
        x: -root.pad
        y: -root.pad
        width: shadowSource.width
        height: shadowSource.height
        visible: false
        layer.enabled: true

        Rectangle {
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            color: "black"
        }
    }

    OpacityMask {
        x: -root.pad
        y: -root.pad
        width: shadowSource.width
        height: shadowSource.height
        source: shadowSource
        maskSource: hole
        invert: true
    }
}
