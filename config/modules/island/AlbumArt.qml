import QtQuick
import Quickshell.Widgets
import "../../common"

// Rounded album art with a glyph fallback when there is no art (or it fails to load).
ClippingRectangle {
    id: root

    property string source: ""
    property int glyphSize: Theme.fontSize

    color: Theme.surface

    Text {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready
        text: "󰎆"
        color: Theme.fgDim
        font.family: Theme.fontMono
        font.pixelSize: root.glyphSize
    }

    Image {
        id: art
        anchors.fill: parent
        source: root.source
        visible: art.status === Image.Ready
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 128
        sourceSize.height: 128
    }
}
