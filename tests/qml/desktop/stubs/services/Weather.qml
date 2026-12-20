pragma Singleton
import QtQuick
QtObject {
    property bool enabled: true
    property bool ok: true
    property bool loading: false
    property real temp: 7.4
    property string unit: "°C"
    property string glyph: "󰖕"
    property string description: "Częściowe zachmurzenie"
    property string location: "Kraków"
    property var days: [{ dayName: "pon", glyph: "󰖕", max: 8 }, { dayName: "wt", glyph: "󰖗", max: 6 }, { dayName: "śr", glyph: "󰖙", max: 9 }, { dayName: "czw", glyph: "󰖐", max: 5 }, { dayName: "pt", glyph: "󰖙", max: 10 }]
}
