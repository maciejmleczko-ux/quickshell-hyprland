import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../services"

// Weather page of the island (click on the weather in the bar):
//   glyph  9.2°C                 Warszawa
//          Pochmurno             ↑ 11°  ↓ 4°
//   ─────────────────────────────────────────
//   Jutro 󰖗 8°/3°   Pn 󰖐 6°/1°   Wt 󰖙 7°/0°
Item {
    id: root

    // Inset of the content from the pill's edge.
    property int margin: Theme.padding + Theme.px(6)

    function deg(v: real): string { return Math.round(v) + "°" }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: Theme.px(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: Weather.glyph
                color: Theme.accent
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontPx(34)
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    text: Weather.tempText
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontPx(22)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: Weather.description
                    color: Theme.fgDim
                    elide: Text.ElideRight
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                spacing: Theme.px(2)

                Text {
                    Layout.alignment: Qt.AlignRight
                    Layout.maximumWidth: Theme.px(140)
                    visible: text !== ""
                    text: Weather.location
                    color: Theme.fg
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.alignment: Qt.AlignRight
                    text: "↑ " + root.deg(Weather.tempMax) + "  ↓ " + root.deg(Weather.tempMin)
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.surface
        }

        // Next three days.
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)

            Repeater {
                model: Weather.days.slice(1, 4)

                Rectangle {
                    id: tile
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: Theme.px(34)
                    radius: Theme.px(9)
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.6)

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.px(6)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: tile.modelData.dayName
                            color: Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: tile.modelData.glyph
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.deg(tile.modelData.max) + "/" + root.deg(tile.modelData.min)
                            color: Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
}
