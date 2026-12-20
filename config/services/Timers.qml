pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Time tools of the sidebar: countdown timer ("Minutnik"), stopwatch ("Stoper") and Pomodoro.
//
// State lives in ~/.local/state/hyprshell/timers.json. Running tools store ABSOLUTE end /
// start timestamps (epoch ms), so time keeps running while the shell is reloaded or not
// running at all: a timer that ran out in the meantime fires as soon as the shell is back,
// a Pomodoro catches up through the phases it missed.
//
// Notifications go through `notify-send` (libnotify-bin), so they show in our own popups;
// the sound is a freedesktop sound (sound-theme-freedesktop) played with pw-play or paplay,
// whichever exists (silently skipped otherwise).
//
// Bar contract: running / label / kind (below).
// From the terminal / Hyprland binds:  qs -c hyprshell ipc call timers <function>
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")
    readonly property string stateFile: root.stateHome + "/hyprshell/timers.json"

    property bool ready: false

    // Current time (epoch ms), ticking only while something runs. Fast (≈30 fps) while a view
    // asks for it (`precise`, e.g. the stopwatch readout with centiseconds), 4×/s otherwise.
    property real now: Date.now()
    property int preciseClients: 0
    readonly property bool precise: root.preciseClients > 0

    // ── Bar contract ─────────────────────────────────────────
    readonly property bool running: st.timerRunning || st.swRunning || st.pomoRunning
    // Most relevant running tool: the countdown (timer / Pomodoro) that ends first,
    // otherwise the stopwatch.
    readonly property string kind: {
        const t = st.timerRunning, p = st.pomoRunning;
        if (t && p) return st.timerEnd <= st.pomoEnd ? "timer" : "pomodoro";
        if (t) return "timer";
        if (p) return "pomodoro";
        if (st.swRunning) return "stopwatch";
        return "";
    }
    // mm:ss or h:mm:ss of `kind`; "" when nothing runs.
    readonly property string label: root.kind === "timer" ? root.formatClock(root.timerLeft, true)
        : root.kind === "pomodoro" ? root.formatClock(root.pomoLeft, true)
        : root.kind === "stopwatch" ? root.formatClock(root.swElapsed, false)
        : ""

    // ── Timer (countdown) ────────────────────────────────────
    readonly property var presets: [1, 5, 10, 25]        // minutes
    readonly property real timerDuration: st.timerDuration
    readonly property bool timerRunning: st.timerRunning
    // Remaining ms (paused: frozen value).
    readonly property real timerLeft: st.timerRunning ? Math.max(0, st.timerEnd - root.now) : st.timerRemaining
    readonly property bool timerPaused: !st.timerRunning && st.timerRemaining > 0 && st.timerRemaining < st.timerDuration
    readonly property bool timerFinished: !st.timerRunning && st.timerRemaining <= 0
    readonly property real timerProgress: st.timerDuration > 0 ? 1 - root.timerLeft / st.timerDuration : 0

    // ── Stopwatch ────────────────────────────────────────────
    readonly property bool swRunning: st.swRunning
    readonly property real swElapsed: st.swRunning ? st.swAccum + Math.max(0, root.now - st.swStart) : st.swAccum
    // Lap totals in ms (oldest first).
    readonly property var laps: st.laps

    // ── Pomodoro ─────────────────────────────────────────────
    readonly property bool pomoRunning: st.pomoRunning
    readonly property string pomoPhase: st.pomoPhase      // "work" | "short" | "long"
    readonly property int pomoCompleted: st.pomoCompleted // finished work sessions in this run
    readonly property int pomoCycleLength: 4
    readonly property real pomoLeft: st.pomoRunning ? Math.max(0, st.pomoEnd - root.now)
        : (st.pomoRemaining > 0 ? st.pomoRemaining : root.phaseMs(st.pomoPhase))
    readonly property real pomoProgress: 1 - root.pomoLeft / Math.max(1, root.phaseMs(st.pomoPhase))
    readonly property bool pomoStarted: st.pomoRunning || st.pomoRemaining > 0 || st.pomoCompleted > 0
    // Dots of the current cycle that are filled (0..4).
    readonly property int pomoDots: st.pomoPhase === "long" ? root.pomoCycleLength
        : st.pomoCompleted % root.pomoCycleLength

    // Sound on/off (stored with the state).
    property alias sound: st.sound

    function phaseMs(phase: string): real {
        const m = phase === "long" ? Settings.pomodoroLongBreak
            : phase === "short" ? Settings.pomodoroShortBreak
            : Settings.pomodoroWork;
        return Math.max(1, m || 1) * 60000;
    }
    function phaseLabel(phase: string): string {
        return phase === "long" ? "Długa przerwa" : phase === "short" ? "Krótka przerwa" : "Praca";
    }

    // ── Formatting ───────────────────────────────────────────
    function pad2(n: int): string { return n < 10 ? "0" + n : "" + n }
    // mm:ss / h:mm:ss. Countdowns round up (shows 00:01 until it really ends).
    function formatClock(ms: real, countdown: bool): string {
        const total = countdown ? Math.ceil(ms / 1000 - 0.0005) : Math.floor(ms / 1000);
        const s = Math.max(0, total);
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
        return h > 0 ? h + ":" + root.pad2(m) + ":" + root.pad2(sec) : root.pad2(m) + ":" + root.pad2(sec);
    }
    // mm:ss.cc (h:mm:ss.cc past an hour) – stopwatch and laps.
    function formatPrecise(ms: real): string {
        const cs = Math.floor(Math.max(0, ms) / 10);
        return root.formatClock(Math.floor(cs / 100) * 1000, false) + "." + root.pad2(cs % 100);
    }
    // Parses "90" (minutes), "1:30" (m:ss), "1:02:03", "1h20m", "45s", "2m30s" → ms (0 = invalid).
    function parseDuration(text: string): real {
        const t = String(text || "").trim().toLowerCase().replace(",", ".");
        if (t === "") return 0;
        if (/^\d+(\.\d+)?$/.test(t)) return Math.round(parseFloat(t) * 60000);
        if (/^\d+(:\d{1,2}){1,2}$/.test(t)) {
            const p = t.split(":").map(x => parseInt(x, 10));
            const s = p.length === 3 ? p[0] * 3600 + p[1] * 60 + p[2] : p[0] * 60 + p[1];
            return s * 1000;
        }
        const re = /(\d+(?:\.\d+)?)\s*(godz|min|sek|h|g|m|s)/g;
        let ms = 0, m, matched = "";
        while ((m = re.exec(t)) !== null) {
            const v = parseFloat(m[1]);
            const u = m[2];
            ms += u.startsWith("h") || u.startsWith("g") ? v * 3600000 : u.startsWith("m") ? v * 60000 : v * 1000;
            matched += m[0];
        }
        return matched.replace(/\s/g, "") === t.replace(/\s/g, "") ? Math.round(ms) : 0;
    }

    // ── Timer API ────────────────────────────────────────────
    function startTimer(minutes: real): void {
        const ms = Math.round(Math.max(1 / 60, minutes) * 60000);
        root.startTimerMs(ms);
    }
    function startTimerMs(ms: real): void {
        root.tickNow();
        st.timerDuration = ms;
        st.timerRemaining = ms;
        st.timerEnd = root.now + ms;
        st.timerRunning = true;
    }
    function toggleTimer(): void {
        root.tickNow();
        if (st.timerRunning) {
            st.timerRemaining = Math.max(0, st.timerEnd - root.now);
            st.timerRunning = false;
        } else {
            const left = st.timerRemaining > 0 ? st.timerRemaining : st.timerDuration;
            st.timerRemaining = left;
            st.timerEnd = root.now + left;
            st.timerRunning = true;
        }
    }
    function resetTimer(): void {
        st.timerRunning = false;
        st.timerRemaining = st.timerDuration;
    }
    // Sets the duration (only while stopped; a running timer is restarted with it).
    function setTimerDuration(ms: real): void {
        ms = Math.max(1000, Math.min(24 * 3600000, Math.round(ms)));
        if (st.timerRunning) { root.startTimerMs(ms); return; }
        st.timerDuration = ms;
        st.timerRemaining = ms;
    }
    // +/- buttons: changes the duration when stopped, extends a running timer.
    function adjustTimer(deltaMs: real): void {
        root.tickNow();
        if (st.timerRunning) {
            const left = Math.max(1000, st.timerEnd - root.now + deltaMs);
            st.timerEnd = root.now + left;
            st.timerDuration = Math.max(st.timerDuration + deltaMs, left);
        } else {
            const base = root.timerPaused ? st.timerRemaining : st.timerDuration;
            root.setTimerDuration(base + deltaMs);
        }
    }

    // ── Stopwatch API ────────────────────────────────────────
    function toggleStopwatch(): void {
        root.tickNow();
        if (st.swRunning) {
            st.swAccum = st.swAccum + Math.max(0, root.now - st.swStart);
            st.swRunning = false;
        } else {
            st.swStart = root.now;
            st.swRunning = true;
        }
    }
    function lap(): void {
        root.tickNow();
        const t = root.swElapsed;
        if (t <= 0) return;
        const l = Array.from(st.laps);
        if (l.length > 0 && l[l.length - 1] === t) return;
        l.push(t);
        st.laps = l.slice(-99);
    }
    function resetStopwatch(): void {
        st.swRunning = false;
        st.swAccum = 0;
        st.swStart = 0;
        st.laps = [];
    }

    // ── Pomodoro API ─────────────────────────────────────────
    function togglePomodoro(): void {
        root.tickNow();
        if (st.pomoRunning) {
            st.pomoRemaining = Math.max(1, st.pomoEnd - root.now);
            st.pomoRunning = false;
        } else {
            const left = st.pomoRemaining > 0 ? st.pomoRemaining : root.phaseMs(st.pomoPhase);
            st.pomoEnd = root.now + left;
            st.pomoRemaining = 0;
            st.pomoRunning = true;
        }
    }
    // Ends the current phase now and moves on (keeps running / paused state).
    function skipPomodoro(): void {
        root.tickNow();
        const next = root.advancePhase();
        if (st.pomoRunning) st.pomoEnd = root.now + root.phaseMs(next);
        else st.pomoRemaining = 0;
        root.notifyPhase(next, false);
    }
    function resetPomodoro(): void {
        st.pomoRunning = false;
        st.pomoRemaining = 0;
        st.pomoPhase = "work";
        st.pomoCompleted = 0;
    }
    function stopAll(): void {
        if (st.timerRunning) root.toggleTimer();
        if (st.swRunning) root.toggleStopwatch();
        if (st.pomoRunning) root.togglePomodoro();
    }

    // Moves st.pomoPhase to the next phase and returns it.
    function advancePhase(): string {
        let next;
        if (st.pomoPhase === "work") {
            st.pomoCompleted = st.pomoCompleted + 1;
            next = st.pomoCompleted % root.pomoCycleLength === 0 ? "long" : "short";
        } else {
            next = "work";
        }
        st.pomoPhase = next;
        return next;
    }

    // ── Notifications & sound ────────────────────────────────
    function notify(title: string, body: string, icon: string, urgency: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Hyprshell", "-i", icon, "-u", urgency, title, body]);
    }
    function playSound(name: string): void {
        if (!st.sound) return;
        const script = 'f="/usr/share/sounds/freedesktop/stereo/$1.oga"; [ -f "$f" ] || exit 0; '
            + 'if command -v pw-play >/dev/null 2>&1; then exec pw-play "$f"; '
            + 'elif command -v paplay >/dev/null 2>&1; then exec paplay "$f"; fi';
        Quickshell.execDetached(["sh", "-c", script, "sh", name]);
    }
    function notifyPhase(phase: string, late: bool): void {
        const mins = Math.round(root.phaseMs(phase) / 60000);
        if (phase === "work")
            root.notify("Pomodoro: czas na pracę", "Skup się przez " + mins + " min.", "alarm-symbolic", "normal");
        else
            root.notify("Pomodoro: " + root.phaseLabel(phase).toLowerCase(),
                        (late ? "Faza zmieniła się, gdy powłoka nie działała. " : "")
                        + "Odpocznij " + mins + " min. Ukończone sesje: " + st.pomoCompleted + ".",
                        "alarm-symbolic", "normal");
        root.playSound(phase === "work" ? "bell" : "complete");
    }

    // ── Ticking ──────────────────────────────────────────────
    function tickNow(): void { root.now = Date.now() }

    function check(): void {
        if (!root.ready) return;
        const t = root.now;
        if (st.timerRunning && t >= st.timerEnd) {
            const late = t - st.timerEnd > 5000;
            st.timerRunning = false;
            st.timerRemaining = 0;
            root.notify("Minutnik", "Minęło " + root.formatClock(st.timerDuration, true)
                        + (late ? " (gdy powłoka nie działała)." : "."), "alarm-symbolic", "critical");
            root.playSound("alarm-clock-elapsed");
        }
        if (st.pomoRunning && t >= st.pomoEnd) {
            // Catch up with phases that ended while the shell was not running.
            let end = st.pomoEnd, next = st.pomoPhase, guard = 0;
            const late = t - end > 5000;
            while (t >= end && guard++ < 64) {
                next = root.advancePhase();
                end += root.phaseMs(next);
            }
            st.pomoEnd = end;
            root.notifyPhase(next, late);
        }
    }

    Timer {
        interval: root.precise ? 33 : 250
        repeat: true
        running: root.running
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            root.check();
        }
    }

    // ── Persistence ──────────────────────────────────────────
    FileView {
        id: file
        path: root.stateFile
        printErrors: false
        onAdapterUpdated: if (root.ready) file.writeAdapter()
        onLoaded: root.markReady()
        onLoadFailed: error => root.markReady()

        JsonAdapter {
            id: st
            property real timerDuration: 5 * 60000
            property real timerRemaining: 5 * 60000
            property real timerEnd: 0
            property bool timerRunning: false

            property real swStart: 0
            property real swAccum: 0
            property bool swRunning: false
            property var laps: []

            property string pomoPhase: "work"
            property int pomoCompleted: 0
            property real pomoEnd: 0
            property real pomoRemaining: 0
            property bool pomoRunning: false

            property bool sound: true
        }
    }

    function markReady(): void {
        if (root.ready) return;
        root.ready = true;
        root.tickNow();
        root.check();
    }

    Timer {
        interval: 1500
        running: !root.ready
        onTriggered: root.markReady()
    }

    IpcHandler {
        target: "timers"

        function startTimer(minutes: int): void { root.startTimer(minutes) }
        function toggleTimer(): void { root.toggleTimer() }
        function resetTimer(): void { root.resetTimer() }
        function toggleStopwatch(): void { root.toggleStopwatch() }
        function lap(): void { root.lap() }
        function resetStopwatch(): void { root.resetStopwatch() }
        function togglePomodoro(): void { root.togglePomodoro() }
        function skipPomodoro(): void { root.skipPomodoro() }
        function resetPomodoro(): void { root.resetPomodoro() }
        function stopAll(): void { root.stopAll() }
        function status(): string {
            return root.running ? root.kind + " " + root.label : "idle";
        }
    }
}
