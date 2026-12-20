pragma Singleton
import QtQuick
QtObject {
    property bool reduceMotion: false
    property bool reduceTransparency: false
    property bool envReduceMotion: false
    property bool shadows: true
    property int thumbHeight: 512
    property int radius: 14
    property int animMs: 180
    property int pressMs: 100
    property real pressScale: 0.96
    property real springStiffness: 5.2
    property real springDampingPanel: 0.5
    property color bgAlt: "#111"
    property color fgDim: "#999"
    property color accent: "#89b4fa"
    property color bg: "#000"
    property string fontMono: "monospace"
    property int fontSizeLarge: 16
    property int fontSizeSmall: 11
    function px(v) { return Math.round(v) }
    function tracking(s) { return 0 }
}
