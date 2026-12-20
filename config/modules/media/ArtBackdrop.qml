import QtQuick
import QtQuick.Effects

// Album art, heavily blurred, as a faint colour wash behind the panel's content (tints the
// glass with the record's colours). Loaded through a Loader by MediaPanel: if
// QtQuick.Effects (qml6-module-qtquick-effects) is missing the panel just has plain glass.
Item {
    id: root

    property string source: ""
    property real strength: 0.22

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 96
        sourceSize.height: 96
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: img
        visible: img.status === Image.Ready
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.25
        opacity: img.status === Image.Ready ? root.strength : 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    }
}
