import QtQuick
import "../../common"

// Card behind most desktop widgets: Theme.bgAlt glass, 1 px edge, top highlight and a soft
// shadow (skipped without QtQuick.Effects). `sc` = the widget's size factor.
Item {
    id: card

    property real sc: 1
    property real radius: Math.round(22 * card.sc)
    property color fill: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, Theme.reduceTransparency ? 0.97 : 0.8)
    property bool shadow: true

    Loader {
        anchors.fill: parent
        active: card.shadow
        source: Qt.resolvedUrl("../../common/GlassShadow.qml")
        onLoaded: {
            item.radius = Qt.binding(() => card.radius);
            item.blur = Qt.binding(() => 34 * card.sc);
            item.offsetY = Qt.binding(() => 10 * card.sc);
            item.color = Qt.binding(() => Qt.rgba(0, 0, 0, Theme.dark ? 0.32 : 0.14));
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        color: card.fill
        border.width: 1
        border.color: Theme.glassEdge
    }
    Rectangle {
        x: card.radius * 0.75
        y: 1
        width: Math.max(0, card.width - x * 2)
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
