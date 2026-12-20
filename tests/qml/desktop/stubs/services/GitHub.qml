pragma Singleton
import QtQuick
QtObject {
    property var cells: { const a = []; for (let i = 0; i < 371; i++) a.push({ level: (i * 7 % 5), count: i % 9, day: 1, month: i % 12, future: false }); return a; }
    property int columns: 53
    property int currentYear: 2026
    property int year: 2026
    property int displayTotal: 1234
    property int total: 1234
    property string error: ""
    property real fetchedAt: 0
    property bool hasCounts: true
    property bool loading: false
    property var monthsShort: ["sty", "lut", "mar", "kwi", "maj", "cze", "lip", "sie", "wrz", "paź", "lis", "gru"]
    property string user: "octocat"
    property var weekly: [3, 5, 2, 8, 6, 9, 4, 7, 5, 6]
    function plural(n) { return "kontrybucji" }
    function refresh() {}
}
