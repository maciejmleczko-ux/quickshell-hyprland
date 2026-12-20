import QtQuick
import ".."
import "../../../common"

// "calendar": month grid (Monday first) with today in the accent; ‹ › switch months on the
// desktop, a click on the title goes back to today. Option "weekNumbers": ISO week column.
WidgetBase {
    id: root

    property var today: new Date()
    property int monthOffset: 0
    readonly property var shown: new Date(root.today.getFullYear(), root.today.getMonth() + root.monthOffset, 1)
    readonly property bool weeks: root.opt("weekNumbers", false) === true
    readonly property bool interactive: !root.editing && !root.preview
    readonly property var monthNames: ["Styczeń", "Luty", "Marzec", "Kwiecień", "Maj", "Czerwiec", "Lipiec",
                                       "Sierpień", "Wrzesień", "Październik", "Listopad", "Grudzień"]

    implicitWidth: root.u(root.weeks ? 312 : 280)
    implicitHeight: root.u(280)

    Timer {
        interval: 60000
        repeat: true
        running: root.live
        onTriggered: root.today = new Date()
    }

    function isoWeek(d: var): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }
    // 42 cells from the Monday on or before the 1st.
    readonly property var cells: {
        const first = root.shown;
        const lead = (first.getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) out.push(new Date(first.getFullYear(), first.getMonth(), 1 - lead + i));
        return out;
    }

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Item {
        id: head
        x: root.u(18)
        y: root.u(14)
        width: parent.width - root.u(36)
        height: root.u(30)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.monthNames[root.shown.getMonth()] + " " + root.shown.getFullYear()
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: root.u(17)
            font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; enabled: root.interactive; cursorShape: Qt.PointingHandCursor; onClicked: root.monthOffset = 0 }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.u(4)
            visible: root.interactive
            Repeater {
                model: [-1, 1]
                Rectangle {
                    required property int modelData
                    width: root.u(26); height: width; radius: width / 2
                    color: navMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.1) : "transparent"
                    Glyph { anchors.centerIn: parent; code: modelData < 0 ? 0xF0141 : 0xF0142; size: root.u(18); color: Theme.fgDim }
                    MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.monthOffset += modelData }
                }
            }
        }
    }

    Grid {
        id: grid
        x: root.u(14)
        anchors.top: head.bottom
        anchors.topMargin: root.u(8)
        columns: root.weeks ? 8 : 7
        readonly property real cell: (root.width - root.u(28)) / columns
        Repeater {
            model: (root.weeks ? [""] : []).concat(["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"])
            Text {
                required property var modelData
                required property int index
                width: grid.cell
                height: root.u(24)
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: (root.weeks ? index - 1 : index) >= 5 ? root.accentColor : Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: root.u(11)
            }
        }
        Repeater {
            model: root.weeks ? 48 : 42
            Item {
                required property int index
                readonly property bool weekCell: root.weeks && index % 8 === 0
                readonly property var d: root.cells[root.weeks ? index - Math.floor(index / 8) - 1 : index] ?? root.cells[0]
                readonly property bool inMonth: d.getMonth() === root.shown.getMonth()
                readonly property bool isToday: d.toDateString() === root.today.toDateString()
                width: grid.cell
                height: root.u(30)
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height) - root.u(3)
                    height: width
                    radius: width / 2
                    visible: parent.isToday && !parent.weekCell
                    color: root.accentColor
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.weekCell ? root.isoWeek(root.cells[Math.floor(index / 8) * 7]) : parent.d.getDate()
                    color: parent.weekCell ? Theme.fgDim : parent.isToday ? Theme.bg : Theme.fg
                    opacity: parent.weekCell ? 0.6 : parent.inMonth ? 1 : 0.3
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(parent.weekCell ? 10 : 13)
                    font.weight: parent.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
