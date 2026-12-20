pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../common"
import "windows.js" as Win

// Hyprland window options set from the settings panel (section "Okna"):
//   rounding          decoration:rounding                       (Settings.windowRoundingManaged)
//   opacity           decoration:active/inactive/fullscreen_opacity (Settings.windowOpacityManaged)
//   dim inactive      decoration:dim_inactive + dim_strength    (Settings.windowDimManaged)
//   per-app opacity   window rules, Settings.windowAppOpacity   [{ class, active, inactive, opaqueFullscreen }]
//   eco effects       decoration:blur:passes 1 + shadows off, only while the low performance
//                     mode is active (Performance.low) and Settings.hyprEcoManaged is on
//
// One mechanism for all of them: a generated include, rewritten atomically and followed by
// `hyprctl reload` (services/windows.js builds the text):
//   hyprlang: ~/.config/hypr/<shell>-settings.conf  – sourced at the end of hypr/<shell>.conf
//   Lua:      ~/.config/hypr/<shell>-settings.lua   – dofile()d at the end of hypr/<shell>.lua
// Both files are kept in sync. An option that is not managed is simply left out, so
// Hyprland's own config value applies ("Z konfiguracji" in the panel).
//
// hyprlang only: sliders preview live with `hyprctl keyword` / `dispatch setprop`, and the
// managed decoration values are re-applied with `hyprctl keyword` after every config reload,
// in case the user's hyprland.conf sets them after the source line. In Lua mode
// (Hyprland 0.55+, no `hyprctl keyword`) changes apply on release, through the file.
//
// IPC:  qs -c <shell> ipc call windows toggleOpaque   – focused window fully opaque / back
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (root.home + "/.config")
    readonly property string confFile: root.configHome + "/hypr/" + Theme.shellName + "-settings.conf"
    readonly property string luaFile: root.configHome + "/hypr/" + Theme.shellName + "-settings.lua"
    readonly property string helper: Quickshell.shellPath("scripts/userfiles.sh")

    // Hyprland.usingLua does not exist in older Quickshell builds.
    readonly property bool lua: Hyprland.usingLua ?? false
    // Hyprland version tag from `hyprctl version -j` ("" until known) → window rule syntax.
    property string versionTag: ""
    readonly property bool newRuleSyntax: Win.newRuleSyntax(root.versionTag)

    readonly property bool managed: Settings.windowRoundingManaged === true
    readonly property bool opacityManaged: Settings.windowOpacityManaged === true
    readonly property bool dimManaged: Settings.windowDimManaged === true
    readonly property int rounding: root.clampRounding(Settings.windowRounding)
    readonly property real activeOpacity: root.clampOpacity(Settings.windowActiveOpacity)
    readonly property real inactiveOpacity: root.clampOpacity(Settings.windowInactiveOpacity)
    readonly property real fullscreenOpacity: root.clampOpacity(Settings.windowFullscreenOpacity)
    readonly property bool dimInactive: Settings.windowDimInactive === true
    readonly property real dimStrength: Math.max(0, Math.min(1, Number(Settings.windowDimStrength) || 0))
    readonly property var appRules: Win.normalizeRules(Settings.windowAppOpacity)
    readonly property bool eco: Settings.hyprEcoManaged === true && Performance.low

    // Hyprland's current values (hyprctl getoption), shown while an option is not managed.
    // -1 = unknown (Lua mode may not answer).
    property int hyprRounding: -1
    property real hyprActiveOpacity: -1
    property real hyprInactiveOpacity: -1
    property bool ready: false

    function clampRounding(v: var): int {
        const n = Math.round(Number(v));
        return isFinite(n) ? Math.max(0, Math.min(30, n)) : 10;
    }
    function clampOpacity(v: var): real {
        const n = Number(v);
        return isFinite(n) ? Math.max(0.1, Math.min(1, n)) : 1;
    }

    // ── Live previews while a slider is dragged (hyprlang only; stored in Settings on release).
    function preview(v: real): void {
        root._keywords({ rounding: root.clampRounding(v) });
    }
    function previewOpacity(active: real, inactive: real): void {
        root._keywords({ active_opacity: root.clampOpacity(active), inactive_opacity: root.clampOpacity(inactive) });
    }
    function previewDim(enabled: bool, strength: real): void {
        root._keywords({ dim_inactive: enabled ? "true" : "false", dim_strength: Math.max(0, Math.min(1, strength)) });
    }
    // Per-app value on the app's open windows.
    function previewApp(cls: string, active: real, inactive: real): void {
        if (root.lua) return;
        const batch = Win.setpropBatch(root.addressesOf(cls), active, inactive);
        if (batch !== "") Quickshell.execDetached(["hyprctl", "--batch", batch]);
    }

    // ── Per-app rules (stored in Settings; the include is rewritten by the change handler).
    function setAppRule(rule: var): void { Settings.windowAppOpacity = Win.setRule(Settings.windowAppOpacity, rule) }
    function removeAppRule(cls: string): void { Settings.windowAppOpacity = Win.removeRule(Settings.windowAppOpacity, cls) }
    function hasAppRule(cls: string): bool {
        const k = String(cls).toLowerCase();
        return root.appRules.some(r => r.class.toLowerCase() === k);
    }

    // App classes of the open windows (for the "Dodaj aplikację" picker), sorted, unique.
    function openClasses(): var {
        const seen = {};
        for (const t of Array.from(Hyprland.toplevels.values)) {
            const c = String(t?.lastIpcObject?.class || t?.wayland?.appId || "").trim();
            if (c !== "" && Win.validClass(c)) seen[c] = true;
        }
        return Object.keys(seen).sort((a, b) => a.toLowerCase().localeCompare(b.toLowerCase()));
    }
    function addressesOf(cls: string): var {
        const k = String(cls).toLowerCase();
        return Array.from(Hyprland.toplevels.values)
            .filter(t => String(t?.lastIpcObject?.class || t?.wayland?.appId || "").toLowerCase() === k)
            .map(t => String(t.address || ""))
            .filter(a => a !== "");
    }

    // Focused window: fully opaque ↔ normal (the `opaque` window property).
    function toggleOpaque(): void {
        if (root.lua) {
            console.warn(Theme.shellName + ": windows toggleOpaque needs `hyprctl dispatch` (hyprlang config)");
            return;
        }
        Quickshell.execDetached(["hyprctl", "dispatch", "setprop", "active", "opaque", "toggle"]);
    }

    // Read Hyprland's values (for the panel).
    function refresh(): void {
        if (!getter.running) getter.running = true;
    }

    // ------------------------------------------------------------ internals --
    property double _lastKeyword: 0
    property var _pendingKeywords: ({})

    function _keywords(map: var): void {
        if (root.lua) return;
        root._pendingKeywords = Object.assign({}, root._pendingKeywords, map);
        keywordDebounce.restart();
    }
    function _flushKeywords(): void {
        const m = root._pendingKeywords;
        root._pendingKeywords = {};
        const cmds = Object.keys(m).map(k => "keyword decoration:" + k + " " + m[k]);
        if (cmds.length === 0) return;
        root._lastKeyword = Date.now();
        Quickshell.execDetached(["hyprctl", "--batch", cmds.join(" ; ")]);
        if ("rounding" in m) root.hyprRounding = Number(m.rounding);
    }
    // The managed decoration values as keywords (hyprlang, after a reload / at startup).
    function _managedKeywords(): var {
        const m = {};
        if (root.managed) m.rounding = root.rounding;
        if (root.opacityManaged) {
            m.active_opacity = root.activeOpacity;
            m.inactive_opacity = root.inactiveOpacity;
            m.fullscreen_opacity = root.fullscreenOpacity;
        }
        if (root.dimManaged) {
            m.dim_inactive = root.dimInactive ? "true" : "false";
            m.dim_strength = root.dimStrength;
        }
        if (root.eco) {
            for (const [k, v] of Win.ecoEntries(root.versionTag)) m[k] = v;
        }
        return m;
    }

    function _spec(): var {
        return {
            name: Theme.shellName,
            rounding: root.managed ? root.rounding : null,
            opacity: root.opacityManaged
                ? { active: root.activeOpacity, inactive: root.inactiveOpacity, fullscreen: root.fullscreenOpacity } : null,
            dim: root.dimManaged ? { enabled: root.dimInactive, strength: root.dimStrength } : null,
            rules: root.appRules,
            newSyntax: root.newRuleSyntax,
            eco: root.eco ? { versionTag: root.versionTag } : null
        };
    }

    // Write both includes; `hyprctl reload` when one of them changed (and `reload` is set).
    property bool _reloadQueued: false
    function _write(reload: bool): void {
        if (!root.ready) return;
        const s = root._spec();
        root._reloadQueued = root._reloadQueued || reload;
        if (writer.running) { writeDebounce.restart(); return; }
        writer.command = ["sh", "-c",
            'a=$(bash "$1" write "$2" "$3"); b=$(bash "$1" write "$4" "$5"); '
            + 'if [ "$6" = 1 ] && [ -n "$a$b" ]; then hyprctl reload >/dev/null; fi',
            "sh", root.helper, root.confFile, Win.confFile(s), root.luaFile, Win.luaFile(s),
            root._reloadQueued ? "1" : "0"];
        root._reloadQueued = false;
        writer.running = true;
    }

    readonly property string specKey: JSON.stringify(root._spec())
    onSpecKeyChanged: if (root.ready) writeDebounce.restart()

    Timer {
        id: keywordDebounce
        interval: 50
        onTriggered: root._flushKeywords()
    }
    Timer {
        id: writeDebounce
        interval: 400
        onTriggered: root._write(true)
    }

    Process { id: writer }

    Process {
        id: getter
        command: ["sh", "-c", "for o in rounding active_opacity inactive_opacity; do "
            + "hyprctl getoption decoration:$o -j 2>/dev/null; echo; echo ---; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                // One JSON object per option (Lua mode / old hyprctl: may be anything).
                const parts = this.text.split(/^---$/m);
                const val = i => {
                    try {
                        const o = JSON.parse(parts[i] || "");
                        const v = Number(o.int ?? o.float ?? o.value);
                        return isFinite(v) ? v : -1;
                    } catch (e) { return -1; }
                };
                const r = val(0);
                if (r >= 0) root.hyprRounding = Math.round(r);
                root.hyprActiveOpacity = val(1);
                root.hyprInactiveOpacity = val(2);
            }
        }
    }

    Process {
        id: versionProc
        command: ["hyprctl", "version", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.versionTag = String(JSON.parse(this.text).tag || ""); } catch (e) { /* unknown: 0.53+ syntax */ }
                root._start();
            }
        }
        onExited: Qt.callLater(root._start)
    }

    // A config reload resets keywords to the config: re-apply the managed values (hyprlang).
    Connections {
        target: Hyprland
        function onRawEvent(event): void {
            if (event.name !== "configreloaded" || root.lua) return;
            resync.restart();
        }
    }
    Timer {
        id: resync
        interval: 350
        onTriggered: {
            const m = root._managedKeywords();
            if (Object.keys(m).length > 0) root._keywords(m);
            else root.refresh();
        }
    }

    // Start once Settings has read settings.json and the Hyprland version is known.
    // The include is (re)generated – also creating it when missing, so the `source` line in
    // <shell>.conf finds it – but Hyprland is only reloaded when the content changed.
    property bool _versionDone: false
    function _start(): void {
        root._versionDone = true;
        if (root.ready || !Settings.ready) return;
        root.ready = true;
        root._write(true);
        const m = root._managedKeywords();
        if (Object.keys(m).length > 0) root._keywords(m);
        root.refresh();
    }
    Connections {
        target: Settings
        function onReadyChanged(): void { if (root._versionDone) Qt.callLater(root._start) }
    }
    Component.onCompleted: versionProc.running = true

    IpcHandler {
        target: "windows"
        // Focused window fully opaque ↔ back to its normal opacity (hyprlang config).
        function toggleOpaque(): void { root.toggleOpaque() }
        // Hyprland's window rule syntax in use for the generated include: "v3" (0.53+) or "v2".
        function ruleSyntax(): string { return root.lua ? "lua" : root.newRuleSyntax ? "v3" : "v2" }
    }
}
