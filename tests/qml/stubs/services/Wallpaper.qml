pragma Singleton
import QtQuick
QtObject {
    property string current: "@IMG@/0.ppm"
    property bool ready: true
    property string defaultWallpaper: "@IMG@/0.ppm"
    property var origin: null
    function toUrl(p) { return p ? "file://" + p : "" }
    function fileName(p) { return p.slice(p.lastIndexOf("/") + 1) }
    function originFor(n) { return origin }
}
