import QtQuick
import QtQuick.Layouts
import "../../common"

// "Kalendarz": month grid (weeks start on Monday, ISO week numbers), Polish names and
// Polish public holidays. ‹ › / ←→ / PageUp/PageDown change the month, Home = today.
Item {
    id: root

    readonly property var monthNames: ["styczeń", "luty", "marzec", "kwiecień", "maj", "czerwiec", "lipiec",
        "sierpień", "wrzesień", "październik", "listopad", "grudzień"]
    readonly property var monthGen: ["stycznia", "lutego", "marca", "kwietnia", "maja", "czerwca", "lipca",
        "sierpnia", "września", "października", "listopada", "grudnia"]
    readonly property var dayNames: ["poniedziałek", "wtorek", "środa", "czwartek", "piątek", "sobota", "niedziela"]
    readonly property var dayShort: ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"]

    // Today, refreshed every minute (midnight rollover).
    property date today: new Date()
    Timer { interval: 60000; repeat: true; running: true; onTriggered: root.today = new Date() }

    property int viewYear: root.today.getFullYear()
    property int viewMonth: root.today.getMonth()
    property var selected: new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())

    function shiftMonth(d: int): void {
        let m = root.viewMonth + d, y = root.viewYear;
        while (m < 0) { m += 12; y--; }
        while (m > 11) { m -= 12; y++; }
        root.viewMonth = m;
        root.viewYear = y;
    }
    function goToday(): void {
        root.today = new Date();
        root.viewYear = root.today.getFullYear();
        root.viewMonth = root.today.getMonth();
        root.selected = new Date(root.viewYear, root.viewMonth, root.today.getDate());
    }

    function sameDay(a, b): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }
    function isoWeek(d): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = (t.getUTCDay() + 6) % 7;
        t.setUTCDate(t.getUTCDate() - day + 3);
        return 1 + Math.floor((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 / 7);
    }
    function dayOfYear(d): int {
        return Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(d.getFullYear(), 0, 1)) / 86400000) + 1;
    }

    // Polish public holidays (dni ustawowo wolne od pracy) of `year`: { "M-D": name }
    function easter(y: int): var {
        const a = y % 19, b = Math.floor(y / 100), c = y % 100, d = Math.floor(b / 4), e = b % 4;
        const f = Math.floor((b + 8) / 25), g = Math.floor((b - f + 1) / 3);
        const h = (19 * a + b - d - g + 15) % 30, i = Math.floor(c / 4), k = c % 4;
        const l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451);
        const month = Math.floor((h + l - 7 * m + 114) / 31), day = ((h + l - 7 * m + 114) % 31) + 1;
        return new Date(y, month - 1, day);
    }
    function holidays(y: int): var {
        const out = {
            "0-1": "Nowy Rok", "0-6": "Trzech Króli", "4-1": "Święto Pracy", "4-3": "Święto Konstytucji 3 Maja",
            "7-15": "Wniebowzięcie NMP", "10-1": "Wszystkich Świętych", "10-11": "Narodowe Święto Niepodległości",
            "11-25": "Boże Narodzenie", "11-26": "Drugi dzień Bożego Narodzenia"
        };
        if (y >= 2025) out["11-24"] = "Wigilia";
        const e = root.easter(y);
        const add = (offset, name) => {
            const d = new Date(e.getFullYear(), e.getMonth(), e.getDate() + offset);
            out[d.getMonth() + "-" + d.getDate()] = name;
        };
        add(0, "Wielkanoc");
        add(1, "Poniedziałek Wielkanocny");
        add(49, "Zielone Świątki");
        add(60, "Boże Ciało");
        return out;
    }
    readonly property var holidayMap: root.holidays(root.viewYear)
    readonly property var selectedHolidays: root.holidays(root.selected.getFullYear())

    // 6 weeks × 7 days starting on the Monday on/before the 1st.
    readonly property var cells: {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        const lead = (first.getDay() + 6) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) out.push(new Date(root.viewYear, root.viewMonth, 1 - lead + i));
        return out;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.px(12)

        // ── Month header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(6)
            Text {
                Layout.fillWidth: true
                text: root.monthNames[root.viewMonth] + " " + root.viewYear
                color: Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeLarge + Theme.fontPx(2)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            ActionButton {
                visible: root.viewYear !== root.today.getFullYear() || root.viewMonth !== root.today.getMonth()
                label: "Dziś"
                size: Theme.px(32)
                tip: "Home"
                onClicked: root.goToday()
            }
            ActionButton { code: 0xF0141; size: Theme.px(32); tip: "←"; onClicked: root.shiftMonth(-1) }
            ActionButton { code: 0xF0142; size: Theme.px(32); tip: "→"; onClicked: root.shiftMonth(1) }
        }

        // ── Grid ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight + Theme.px(20)
            radius: Theme.radius
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.35)
            border.width: 1
            border.color: Theme.glassEdge

            WheelHandler {
                onWheel: event => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
            }

            Column {
                id: grid
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.px(10)
                spacing: Theme.px(2)
                readonly property real cellW: width / 8
                readonly property real cellH: Math.min(Theme.px(38), cellW)

                Row {
                    Text {
                        width: grid.cellW; height: Theme.px(24)
                        text: "tydz."
                        color: Theme.fgDim; opacity: 0.6
                        font.family: Theme.fontMono; font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                    Repeater {
                        model: root.dayShort
                        Text {
                            required property var modelData
                            required property int index
                            width: grid.cellW; height: Theme.px(24)
                            text: modelData
                            color: index >= 5 ? Theme.accentAlt : Theme.fgDim
                            font.family: Theme.fontMono; font.pixelSize: Theme.fontSizeSmall
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                Repeater {
                    model: 6
                    Row {
                        id: week
                        required property int index
                        Text {
                            width: grid.cellW; height: grid.cellH
                            text: root.isoWeek(root.cells[week.index * 7])
                            color: Theme.fgDim; opacity: 0.6
                            font.family: Theme.fontMono; font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                        Repeater {
                            model: 7
                            Item {
                                id: cell
                                required property int index
                                readonly property var date: root.cells[week.index * 7 + cell.index]
                                readonly property bool inMonth: cell.date.getMonth() === root.viewMonth
                                readonly property bool isToday: root.sameDay(cell.date, root.today)
                                readonly property bool isSelected: root.sameDay(cell.date, root.selected)
                                readonly property bool holiday: cell.inMonth && root.holidayMap[cell.date.getMonth() + "-" + cell.date.getDate()] !== undefined
                                width: grid.cellW; height: grid.cellH

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, parent.height) - Theme.px(4)
                                    height: width
                                    radius: Theme.radiusSmall
                                    color: cell.isToday ? Theme.accent
                                        : cell.isSelected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                        : cellMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08) : "transparent"
                                    border.width: cell.isSelected && !cell.isToday ? 1 : 0
                                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6)
                                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: cell.date.getDate()
                                    color: cell.isToday ? Theme.bg
                                        : !cell.inMonth ? Qt.rgba(Theme.fgDim.r, Theme.fgDim.g, Theme.fgDim.b, 0.4)
                                        : cell.holiday || cell.index === 6 ? Theme.bad
                                        : cell.index === 5 ? Theme.accentAlt : Theme.fg
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize
                                    font.weight: cell.isToday ? Font.Bold : Font.Normal
                                }
                                Rectangle {
                                    visible: cell.holiday
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: Theme.px(5)
                                    width: Theme.px(4); height: width; radius: width / 2
                                    color: cell.isToday ? Theme.bg : Theme.bad
                                }
                                MouseArea {
                                    id: cellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selected = cell.date;
                                        if (!cell.inMonth) { root.viewYear = cell.date.getFullYear(); root.viewMonth = cell.date.getMonth(); }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Selected day ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(4)
            readonly property var d: root.selected
            Text {
                Layout.fillWidth: true
                text: root.dayNames[(parent.d.getDay() + 6) % 7] + ", " + parent.d.getDate() + " " + root.monthGen[parent.d.getMonth()] + " " + parent.d.getFullYear()
                color: Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Text {
                readonly property string h: root.selectedHolidays[parent.d.getMonth() + "-" + parent.d.getDate()] ?? ""
                visible: h !== ""
                text: "● " + h
                color: Theme.bad
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
            }
            Text {
                Layout.fillWidth: true
                readonly property int yearDays: (new Date(parent.d.getFullYear(), 1, 29).getMonth() === 1) ? 366 : 365
                readonly property int diff: Math.round((new Date(parent.d.getFullYear(), parent.d.getMonth(), parent.d.getDate())
                    - new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())) / 86400000)
                text: "tydzień " + root.isoWeek(parent.d) + " · dzień " + root.dayOfYear(parent.d) + "/" + yearDays
                    + (diff === 0 ? " · dziś" : diff === 1 ? " · jutro" : diff === -1 ? " · wczoraj"
                       : diff > 0 ? " · za " + diff + " dni" : " · " + (-diff) + " dni temu")
                color: Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.Wrap
            }
        }

        // ── Upcoming holidays ──
        Text {
            Layout.topMargin: Theme.px(6)
            text: "NAJBLIŻSZE ŚWIĘTA"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
            font.letterSpacing: Theme.px(1.5)
        }
        Repeater {
            model: {
                const t = new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate());
                const out = [];
                for (const y of [t.getFullYear(), t.getFullYear() + 1]) {
                    const h = root.holidays(y);
                    for (const k in h) {
                        const [m, d] = k.split("-").map(Number);
                        const date = new Date(y, m, d);
                        if (date >= t) out.push({ date: date, name: h[k] });
                    }
                }
                out.sort((a, b) => a.date - b.date);
                return out.slice(0, 3);
            }
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Text {
                    Layout.preferredWidth: Theme.px(64)
                    text: modelData.date.getDate() + " " + root.monthGen[modelData.date.getMonth()].slice(0, 3)
                    color: Theme.accent
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.name
                    color: Theme.fg
                    elide: Text.ElideRight
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
