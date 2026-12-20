import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../services"

// "System": CPU, RAM, disk /, temperature, uptime and load. The values come from the shared
// sampler (services/SystemStats.qml) – the same one the desktop widgets use, so the sidebar
// and the widgets never sample twice. It runs only while a consumer exists: this page
// acquires it while it is loaded (sidebar open on this tool).
Item {
    id: root

    Component.onCompleted: SystemStats.acquire()
    Component.onDestruction: SystemStats.release()

    readonly property real cpu: SystemStats.cpu            // 0..1
    readonly property var cpuHistory: SystemStats.cpuHistory
    readonly property real memTotal: SystemStats.memTotal  // KiB
    readonly property real memUsed: SystemStats.memUsed
    readonly property real swapTotal: SystemStats.swapTotal
    readonly property real swapUsed: SystemStats.swapUsed
    readonly property var memHistory: SystemStats.memHistory
    readonly property var rootDisk: SystemStats.disk("/")
    readonly property real diskUsed: root.rootDisk?.used ?? 0   // bytes
    readonly property real diskSize: root.rootDisk?.size ?? 0
    readonly property real temp: SystemStats.hasTemp ? SystemStats.temp : -1 // °C, -1 = unknown
    readonly property var tempHistory: SystemStats.tempHistory
    readonly property real uptime: SystemStats.uptime      // s
    readonly property string load: SystemStats.load

    function gib(kib: real): string { return (kib / 1048576).toFixed(1) }
    function bytes(b: real): string {
        if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB";
        return (b / 1e9).toFixed(b >= 1e11 ? 0 : 1) + " GB";
    }
    function uptimeText(s: real): string {
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60);
        if (d > 0) return d + " d " + h + " godz.";
        if (h > 0) return h + " godz. " + m + " min";
        return m + " min";
    }
    function levelColor(f: real): color {
        return f >= 0.9 ? Theme.bad : f >= 0.7 ? Theme.warn : Theme.accent;
    }

    // ── UI ──
    component Card: Rectangle {
        radius: Theme.radius
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.35)
        border.width: 1
        border.color: Theme.glassEdge
    }
    component Caption: Text {
        color: Theme.fgDim
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
        font.letterSpacing: Theme.px(1.5)
    }
    component BigValue: Text {
        color: Theme.fg
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontPx(30)
        font.weight: Font.Medium
        font.letterSpacing: -0.02 * font.pixelSize
    }
    component Small: Text {
        color: Theme.fgDim
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            width: parent.width
            spacing: Theme.px(10)

            // CPU
            Card {
                Layout.fillWidth: true
                implicitHeight: Theme.px(112)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.px(14)
                    spacing: Theme.px(2)
                    RowLayout {
                        Glyph { code: 0xF0EE0; size: Theme.fontSize; color: root.levelColor(root.cpu) } // cpu-64-bit
                        Caption { text: "PROCESOR"; Layout.fillWidth: true }
                        Small { text: "load " + root.load }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.px(12)
                        BigValue {
                            Layout.preferredWidth: Theme.px(92)
                            text: Math.round(root.cpu * 100) + "%"
                        }
                        Sparkline {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            values: root.cpuHistory
                            maxValue: 1
                            color: root.levelColor(root.cpu)
                        }
                    }
                }
            }

            // RAM
            Card {
                Layout.fillWidth: true
                implicitHeight: Theme.px(112)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.px(14)
                    spacing: Theme.px(2)
                    RowLayout {
                        Glyph { code: 0xF035B; size: Theme.fontSize; color: Theme.accentAlt } // memory
                        Caption { text: "PAMIĘĆ"; Layout.fillWidth: true }
                        Small {
                            text: root.gib(root.memUsed) + " / " + root.gib(root.memTotal) + " GiB"
                                + (root.swapTotal > 0 ? "  swap " + root.gib(root.swapUsed) : "")
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.px(12)
                        BigValue {
                            Layout.preferredWidth: Theme.px(92)
                            text: root.memTotal > 0 ? Math.round(root.memUsed / root.memTotal * 100) + "%" : "–"
                        }
                        Sparkline {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            values: root.memHistory
                            maxValue: 1
                            color: Theme.accentAlt
                        }
                    }
                }
            }

            // Disk + temperature
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(10)

                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: Theme.px(104)
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.px(14)
                        spacing: Theme.px(4)
                        RowLayout {
                            Glyph { code: 0xF02CA; size: Theme.fontSize; color: Theme.fgDim } // harddisk
                            Caption { text: "DYSK /"; Layout.fillWidth: true }
                        }
                        BigValue {
                            text: root.diskSize > 0 ? Math.round(root.diskUsed / root.diskSize * 100) + "%" : "–"
                            font.pixelSize: Theme.fontPx(24)
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: Theme.px(4)
                            radius: height / 2
                            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                            Rectangle {
                                readonly property real f: root.diskSize > 0 ? root.diskUsed / root.diskSize : 0
                                width: parent.width * f
                                height: parent.height
                                radius: parent.radius
                                color: root.levelColor(f)
                            }
                        }
                        Small {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.diskSize > 0 ? "wolne " + root.bytes(root.diskSize - root.diskUsed) : ""
                        }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: Theme.px(104)
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.px(14)
                        spacing: Theme.px(4)
                        RowLayout {
                            Glyph { code: 0xF050F; size: Theme.fontSize; color: root.temp >= 85 ? Theme.bad : root.temp >= 70 ? Theme.warn : Theme.good } // thermometer
                            Caption { text: "TEMP."; Layout.fillWidth: true }
                        }
                        BigValue {
                            text: root.temp >= 0 ? Math.round(root.temp) + "°C" : "–"
                            font.pixelSize: Theme.fontPx(24)
                        }
                        Sparkline {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.tempHistory.length > 1
                            values: root.tempHistory
                            maxValue: 100
                            color: root.temp >= 85 ? Theme.bad : root.temp >= 70 ? Theme.warn : Theme.good
                        }
                    }
                }
            }

            // Uptime
            Card {
                Layout.fillWidth: true
                implicitHeight: Theme.px(48)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.px(14)
                    anchors.rightMargin: Theme.px(14)
                    Glyph { code: 0xF0150; size: Theme.fontSize; color: Theme.fgDim } // clock-outline
                    Caption { text: "CZAS PRACY"; Layout.fillWidth: true }
                    Text {
                        text: root.uptimeText(root.uptime)
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize
                    }
                }
            }

            Small {
                Layout.fillWidth: true
                Layout.topMargin: Theme.px(2)
                wrapMode: Text.Wrap
                text: "Odświeżane co " + (Performance.low ? "5" : "1,5") + " s, tylko gdy ta karta (albo widżet systemu na pulpicie) jest widoczna."
                opacity: 0.7
            }
        }
    }
}
