import QtQuick

// Translucent "glass" surface: Theme.glass fill, 1 px edge + top highlight (light catching
// the material), large soft knock-out shadow (GlassShadow.qml, optional). Real backdrop
// blur comes from Hyprland layer rules (hypr/hyprshell.conf / .lua).
//
// Children are drawn on top of the glass. Optional enter / exit motion: set `motion: true`
// and drive `shown`; the panel then scales Theme.enterScale → 1, fades and slides from
// (`originX`, `originY`) – a point in the parent's coordinates, normally the bottom edge of
// the Dynamic Island – and goes back the same way. Springs come from Behaviors, so a
// reversal mid-flight starts from the current value. With Theme.reduceMotion only the
// opacity cross-fade is left.
Item {
    id: root

    // false = motion only (no fill, edge, highlight or shadow): a wrapper that animates a
    // group of separate glass tiles together (power menu).
    property bool material: true
    property real radius: Theme.radiusLarge
    property color fill: Theme.glass
    // 1 px edge (inner stroke); e.g. Theme.bad for critical notifications.
    property color edge: Theme.glassEdge
    property bool shadow: true
    property real shadowBlur: Theme.px(44)
    property real shadowOffsetY: Theme.px(16)
    property color shadowColor: Theme.shadowColor

    // ── Enter / exit ────────────────────────────────────────
    property bool motion: false
    property bool shown: true
    property real originX: root.x + root.width / 2
    property real originY: root.y

    property real presenceScale: root.shown ? 1 : Theme.enterScale
    property real presenceOffset: root.shown ? 0 : Theme.enterOffset
    Behavior on presenceScale { enabled: root.motion && !Theme.reduceMotion; PanelSpring { epsilon: 0.001 } }
    Behavior on presenceOffset { enabled: root.motion && !Theme.reduceMotion; PanelSpring {} }

    opacity: root.motion ? (root.shown ? 1 : 0) : 1
    Behavior on opacity {
        enabled: root.motion
        NumberAnimation { duration: root.shown ? Theme.fadeInMs : Theme.fadeOutMs; easing.type: Easing.OutCubic }
    }
    visible: root.opacity > 0.001

    transform: [
        Scale {
            origin.x: root.originX - root.x
            origin.y: root.originY - root.y
            xScale: root.presenceScale
            yScale: root.presenceScale
        },
        Translate { y: root.presenceOffset }
    ]

    // ── Material ────────────────────────────────────────────
    // The shadow holds two offscreen layers (shadow + knock-out mask) as big as the panel
    // plus the blur: it only exists while the panel is visible, and not at all in the low
    // performance mode (Theme.shadows).
    Loader {
        anchors.fill: parent
        active: root.material && root.shadow && root.visible && Theme.shadows
        source: Qt.resolvedUrl("GlassShadow.qml")
        onLoaded: {
            item.radius = Qt.binding(() => root.radius);
            item.blur = Qt.binding(() => root.shadowBlur);
            item.offsetY = Qt.binding(() => root.shadowOffsetY);
            item.color = Qt.binding(() => root.shadowColor);
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.material
        radius: root.radius
        color: root.fill
        border.width: 1
        border.color: root.edge
    }

    // Top highlight: 1 px of light along the upper edge, fading out towards the corners.
    Rectangle {
        visible: root.material
        x: root.radius * 0.75
        y: 1
        width: Math.max(0, root.width - x * 2)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.2; color: Theme.glassHighlight }
            GradientStop { position: 0.8; color: Theme.glassHighlight }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
