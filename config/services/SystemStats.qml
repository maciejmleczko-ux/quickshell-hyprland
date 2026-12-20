pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// System statistics shared by the desktop widgets (modules/desktop/widgets/Sys*.qml).
// Sampling runs only while at least one consumer is visible: a widget calls acquire() when
// it becomes live (desktop not covered by windows, or the editor is open) and release()
// when it stops – the same pattern as Cava.
//
// Consumers: the desktop widgets and the sidebar's "System" page – one sampler for all.
//
//   every 1.5 s  /proc/stat (CPU), /proc/meminfo, /proc/net/dev, /proc/uptime, /proc/loadavg
//                (5 s in the low performance mode, services/Performance.qml)
//   every 5 s    CPU temperature (hwmon coretemp / k10temp / zenpower / cpu_thermal, else
//                x86_pkg_temp, else the hottest thermal zone; hasTemp = false when none)
//   every 30 s   `df` of the watched mount points, battery (/sys/class/power_supply/BAT*)
// Everything but `df` is read in-process (FileView): the temperature sensor and the battery
// are looked up once by a small shell probe, then their sysfs files are re-read directly –
// no process is spawned per sample.
Singleton {
    id: root

    readonly property int historyLength: 48
    property int consumers: 0
    readonly property bool active: root.consumers > 0

    function acquire(): void { root.consumers++ }
    function release(): void { root.consumers = Math.max(0, root.consumers - 1) }

    // ── Values ──────────────────────────────────────────────
    property real cpu: 0                // 0..1
    property var cpuHistory: []
    property real memTotal: 0           // KiB
    property real memUsed: 0
    readonly property real mem: root.memTotal > 0 ? root.memUsed / root.memTotal : 0
    property var memHistory: []
    property real swapTotal: 0
    property real swapUsed: 0
    property real rxRate: 0             // bytes/s, all interfaces but lo
    property real txRate: 0
    property var rxHistory: []
    property var txHistory: []
    property real temp: -1              // °C, -1 = unknown
    property bool hasTemp: false
    property var tempHistory: []
    property real uptime: 0             // s
    property string load: ""
    property bool hasBattery: false
    property real battery: 0            // 0..1
    property string batteryStatus: ""   // Charging | Discharging | Full | Not charging
    readonly property bool charging: root.batteryStatus === "Charging" || root.batteryStatus === "Full"
    // { "/": { used, size }, "/home": … } – bytes, for the mounts in `mounts`.
    property var disks: ({})

    // Mount points the disk widgets want (watchMount / unwatchMount, counted).
    property var mountRefs: ({ "/": 0 })
    readonly property var mounts: Object.keys(root.mountRefs).filter(m => root.mountRefs[m] > 0 || m === "/")
    function watchMount(m: string): void {
        const r = Object.assign({}, root.mountRefs);
        r[m] = (r[m] || 0) + 1;
        root.mountRefs = r;
        if (root.active) Qt.callLater(root.runDf);
    }
    function unwatchMount(m: string): void {
        const r = Object.assign({}, root.mountRefs);
        r[m] = Math.max(0, (r[m] || 0) - 1);
        root.mountRefs = r;
    }
    function disk(m: string): var { return root.disks[m] ?? null }

    property var _prevCpu: null
    property var _prevNet: null

    function push(arr, v): var {
        const a = Array.from(arr);
        a.push(v);
        return a.length > root.historyLength ? a.slice(a.length - root.historyLength) : a;
    }

    function runDf(): void { if (!dfProc.running) dfProc.running = true }

    onActiveChanged: if (root.active) { root._prevNet = null; }

    Timer {
        interval: Performance.statsMs > 0 ? Performance.statsMs : 1500
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            statFile.reload();
            memFile.reload();
            netFile.reload();
            upFile.reload();
            loadFile.reload();
        }
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            if (root.tempPath !== "") tempFile.reload();
            else if (!root.tempProbed && !tempProbe.running) tempProbe.running = true;
        }
    }
    Timer {
        interval: 30000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: {
            root.runDf();
            if (root.batPath !== "") { batCapFile.reload(); batStatusFile.reload(); }
            else if (!root.batProbed && !batProbe.running) batProbe.running = true;
        }
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const v = (statFile.text().split("\n")[0] || "").trim().split(/\s+/).slice(1, 9).map(Number);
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
            root.memHistory = root.push(root.memHistory, root.mem);
        }
    }
    FileView {
        id: netFile
        path: "/proc/net/dev"
        printErrors: false
        onLoaded: {
            let rx = 0, tx = 0;
            for (const l of netFile.text().split("\n").slice(2)) {
                const p = l.trim().split(/[:\s]+/);
                if (p.length < 10 || p[0] === "lo") continue;
                rx += Number(p[1]) || 0;
                tx += Number(p[9]) || 0;
            }
            const now = Date.now();
            const prev = root._prevNet;
            if (prev && now > prev.t && rx >= prev.rx && tx >= prev.tx) {
                const dt = (now - prev.t) / 1000;
                root.rxRate = (rx - prev.rx) / dt;
                root.txRate = (tx - prev.tx) / dt;
                root.rxHistory = root.push(root.rxHistory, root.rxRate);
                root.txHistory = root.push(root.txHistory, root.txRate);
            }
            root._prevNet = { t: now, rx: rx, tx: tx };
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

    // ── Temperature: probe once for the sensor file, then read it directly ──
    property string tempPath: ""
    property bool tempProbed: false
    function setTemp(raw: string): void {
        const v = parseInt(String(raw).trim(), 10);
        if (isNaN(v) || v <= 0) { root.temp = -1; root.hasTemp = false; return; }
        root.temp = v / 1000;
        root.hasTemp = true;
        root.tempHistory = root.push(root.tempHistory, root.temp);
    }
    Process {
        id: tempProbe
        // Prints the path of the CPU temperature file (m°C), or nothing.
        command: ["sh", "-c",
            "for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); "
            + "case \"$n\" in coretemp|k10temp|zenpower|cpu_thermal|soc_thermal) [ -r \"$h/temp1_input\" ] && echo \"$h/temp1_input\" && exit 0;; esac; done; "
            + "for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat \"$z/type\" 2>/dev/null)\" = x86_pkg_temp ] && echo \"$z/temp\" && exit 0; done; "
            + "best=; max=-1; for z in /sys/class/thermal/thermal_zone*/temp; do v=$(cat \"$z\" 2>/dev/null) || continue; "
            + "[ \"$v\" -gt \"$max\" ] 2>/dev/null && max=$v && best=$z; done; [ -n \"$best\" ] && echo \"$best\""]
        stdout: StdioCollector {
            onStreamFinished: {
                root.tempProbed = true;
                root.tempPath = this.text.trim().split("\n")[0] || "";
                if (root.tempPath === "") { root.temp = -1; root.hasTemp = false; }
            }
        }
    }
    FileView {
        id: tempFile
        path: root.tempPath
        printErrors: false
        onLoaded: root.setTemp(tempFile.text())
        // Sensor gone (driver reloaded …): look it up again on the next tick.
        onLoadFailed: { root.tempPath = ""; root.tempProbed = false; }
    }

    // ── Battery: probe once for the BAT* directory, then read capacity + status ──
    property string batPath: ""
    property bool batProbed: false
    Process {
        id: batProbe
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"$b\" && exit 0; done; exit 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.batProbed = true;
                root.batPath = this.text.trim().split("\n")[0] || "";
                root.hasBattery = root.batPath !== "";
            }
        }
    }
    FileView {
        id: batCapFile
        path: root.batPath !== "" ? root.batPath + "/capacity" : ""
        printErrors: false
        onLoaded: {
            const c = parseInt(batCapFile.text().trim(), 10);
            root.hasBattery = !isNaN(c);
            if (root.hasBattery) root.battery = Math.max(0, Math.min(1, c / 100));
        }
        onLoadFailed: { root.batPath = ""; root.batProbed = false; root.hasBattery = false; }
    }
    FileView {
        id: batStatusFile
        path: root.batPath !== "" ? root.batPath + "/status" : ""
        printErrors: false
        onLoaded: root.batteryStatus = batStatusFile.text().trim()
    }
    Process {
        id: dfProc
        // One "used size<TAB>mount" line per mount point that exists.
        command: ["sh", "-c", "for m do v=$(df -B1 --output=used,size -- \"$m\" 2>/dev/null | tail -n1) && printf '%s\\t%s\\n' \"$v\" \"$m\"; done",
                  "sh"].concat(root.mounts)
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const l of this.text.split("\n")) {
                    const tab = l.indexOf("\t");
                    if (tab < 0) continue;
                    const v = l.slice(0, tab).trim().split(/\s+/).map(Number);
                    if (v.length >= 2 && v[1] > 0) out[l.slice(tab + 1)] = { used: v[0], size: v[1] };
                }
                root.disks = out;
            }
        }
    }
}
