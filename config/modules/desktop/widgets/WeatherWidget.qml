import QtQuick
import ".."
import "../../../common"
import "../../../services"

// "weather": current conditions and (option "forecast") the next days from the shared
// Open-Meteo service (services/Weather.qml, same data as the island's weather card).
WidgetBase {
    id: root

    readonly property bool forecast: root.opt("forecast", true) !== false
    implicitWidth: root.u(300)
    implicitHeight: col.implicitHeight + root.u(34)

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Column {
        id: col
        x: root.u(20)
        y: root.u(16)
        width: parent.width - root.u(40)
        spacing: root.u(10)

        Item {
            width: parent.width
            height: root.u(66)
            Text {
                id: glyph
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.ok ? Weather.glyph : "󰖐"
                color: root.accentColor
                font.family: Theme.fontMono
                font.pixelSize: root.u(52)
            }
            Column {
                anchors.left: glyph.right
                anchors.leftMargin: root.u(14)
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: Weather.ok ? Math.round(Weather.temp) + Weather.unit : "–"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: root.u(34)
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.03 * (root.u(34))
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: !Weather.enabled ? "Pogoda wyłączona w ustawieniach"
                        : Weather.ok ? Weather.description + (Weather.location ? " · " + Weather.location : "")
                        : Weather.loading ? "Pobieranie…" : "Brak danych"
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: root.u(13)
                }
            }
        }
        Row {
            visible: root.forecast && Weather.ok && Weather.days.length > 1
            width: parent.width
            Repeater {
                model: Weather.days.slice(0, 5)
                Column {
                    required property var modelData
                    required property int index
                    width: col.width / Math.min(5, Weather.days.length)
                    spacing: root.u(2)
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: index === 0 ? "Dziś" : modelData.dayName
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: root.u(12)
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.glyph
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: root.u(20)
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Math.round(modelData.max) + "°"
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: root.u(12)
                    }
                }
            }
        }
    }
}
