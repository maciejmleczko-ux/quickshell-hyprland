import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"

// "clock-world": up to four cities with their UTC offsets (option "cities":
// "Tokio +9, Nowy Jork -5, Londyn +0"), local time first. Day / night dot per city.
WidgetBase {
    id: root

    property var now: new Date()
    readonly property var cities: D.parseCities(root.opt("cities", ""))
    readonly property int localOffset: -root.now.getTimezoneOffset()

    implicitWidth: root.u(360)
    implicitHeight: col.implicitHeight + root.u(32)

    Timer {
        interval: 5000
        repeat: true
        running: root.live || root.preview
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Column {
        id: col
        x: root.u(20)
        y: root.u(16)
        width: parent.width - root.u(40)
        spacing: root.u(6)

        Repeater {
            model: [{ name: "Tutaj", offset: root.localOffset, here: true }].concat(root.cities)
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property var t: D.zoneTime(root.now.getTime(), row.modelData.offset, root.localOffset)
                readonly property bool day: row.t.h >= 7 && row.t.h < 19
                width: col.width
                height: root.u(row.index === 0 ? 44 : 30)

                Rectangle {
                    width: root.u(8)
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: row.day ? Theme.warn : Theme.accentAlt
                    opacity: 0.9
                }
                Text {
                    x: root.u(18)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - clock.width - root.u(8)
                    elide: Text.ElideRight
                    text: row.modelData.name + (row.t.dayShift > 0 ? "  · jutro" : row.t.dayShift < 0 ? "  · wczoraj" : "")
                    color: row.index === 0 ? Theme.fg : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: root.u(row.index === 0 ? 18 : 15)
                    font.weight: row.index === 0 ? Font.DemiBold : Font.Normal
                }
                Text {
                    id: clock
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: D.hm(row.t.h, row.t.m, true)
                    color: row.index === 0 ? root.accentColor : Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(row.index === 0 ? 34 : 22)
                    font.weight: Font.Medium
                }
            }
        }
    }
}
