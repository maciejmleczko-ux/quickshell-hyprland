import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../common"

// "System": CPU, RAM, disk /, temperature, uptime and load. Sampled only while this page
// exists (sidebar open on this tool): /proc/stat, /proc/meminfo, /proc/uptime and
// /proc/loadavg every 2 s, temperature every 4 s, `df /` every 30 s.
Item {
    id: root

    readonly property int historyLength: 40

    property real cpu: 0            // 0..1
    property var cpuHistory: []
    property real memTotal: 0       // KiB
    property real memUsed: 0
    property real swapTotal: 0
    property real swapUsed: 0
    property var memHistory: []
    property real diskUsed: 0       // bytes
    property real diskSize: 0
    property real temp: -1          // °C, -1 = unknown
    property var tempHistory: []
    property real uptime: 0         // s
    property string load: ""

    property var _prevCpu: null

    function push(arr, v): var {
        const a = Array.from(arr);
        a.push(v);
        return a.length > root.historyLength ? a.slice(a.length - root.historyLength) : a;
    }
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

    function sample(): void {
        statFile.reload();
        memFile.reload();
        upFile.reload();
        loadFile.reload();
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
    Timer {
        interval: 4000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: if (!tempProc.running) tempProc.running = true
    }
    Timer {
        interval: 30000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: if (!dfProc.running) dfProc.running = true
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const line = statFile.text().split("\n")[0] || "";
            const v = line.trim().split(/\s+/).slice(1, 9).map(Number);
            if (v.length < 4) return;
            const total = v.reduce((a, b) => a + b, 0);
            const idle = v[3] + (v[4] || 0);
            const p = root._prevCpu;
            if (p && total > p.total) {
                root.cpu = Math.max(0, Math.min(1, 1 - (idle - p.idle) / (total - p.total)));
                root.cpuHistory = root.push(root.cpuHistory, root.cpu);
            }
            root._prevCpu = { total: total, idle: idle };
        }
    }
    FileView {
        id: memFile
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: {
            const m = {};
            for (const l of memFile.text().split("\n")) {
                const r = /^(\w+):\s+(\d+)/.exec(l);
                if (r) m[r[1]] = Number(r[2]);
            }
            if (!m.MemTotal) return;
            root.memTotal = m.MemTotal;
            root.memUsed = m.MemTotal - (m.MemAvailable ?? (m.MemFree + (m.Buffers || 0) + (m.Cached || 0)));
            root.swapTotal = m.SwapTotal || 0;
            root.swapUsed = (m.SwapTotal || 0) - (m.SwapFree || 0);
            root.memHistory = root.push(root.memHistory, root.memUsed / root.memTotal);
        }
    }
    FileView {
        id: upFile
        path: "/proc/uptime"
        printErrors: false
        onLoaded: root.uptime = parseFloat(upFile.text()) || 0
    }
    FileView {
        id: loadFile
        path: "/proc/loadavg"
        printErrors: false
        onLoaded: root.load = loadFile.text().split(" ").slice(0, 3).join("  ")
    }

    // CPU package temperature: hwmon coretemp / k10temp / zenpower / cpu_thermal first,
    // then the x86_pkg_temp thermal zone, then the hottest thermal zone. Prints m°C.
    Process {
        id: tempProc
        command: ["sh", "-c",
            "for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); "
            + "case \"$n\" in coretemp|k10temp|zenpower|cpu_thermal|soc_thermal) cat \"$h/temp1_input\" 2>/dev/null && exit 0;; esac; done; "
            + "for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat \"$z/type\" 2>/dev/null)\" = x86_pkg_temp ] && cat \"$z/temp\" && exit 0; done; "
            + "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(this.text.trim(), 10);
                if (isNaN(v) || v <= 0) { root.temp = -1; return; }
                root.temp = v / 1000;
                root.tempHistory = root.push(root.tempHistory, root.temp);
            }
        }
    }
    Process {
        id: dfProc
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.trim().split("\n");
                const v = (l[l.length - 1] || "").trim().split(/\s+/).map(Number);
                if (v.length >= 2 && v[1] > 0) { root.diskUsed = v[0]; root.diskSize = v[1]; }
            }
        }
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
                text: "Odświeżane co 2 s, tylko gdy ta karta jest otwarta."
                opacity: 0.7
            }
        }
    }
}
