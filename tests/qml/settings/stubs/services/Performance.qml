pragma Singleton
import QtQuick
// Performance stub (services/Performance.qml): balanced profile, switchable from tests.
QtObject {
    property string mode: "auto"
    property bool onBattery: false
    property bool low: false
    readonly property string level: low ? "low" : "balanced"
    readonly property bool reduceMotion: low
    readonly property bool reduceTransparency: low
    readonly property bool shadows: !low
    readonly property int cavaFps: low ? 30 : 60
    readonly property int statsMs: low ? 5000 : 1500
    readonly property int thumbHeight: low ? 360 : 512
}
