pragma Singleton
import QtQuick
QtObject {
    readonly property int bars: 32
    property bool running: true
    property int consumers: 0
    property var values: { const a = []; for (let i = 0; i < 32; i++) a.push(0.15 + 0.8 * Math.abs(Math.sin(i * 0.45)) * (1 - i / 40)); return a; }
    function acquire() { consumers++ }
    function release() { consumers = Math.max(0, consumers - 1) }
}
