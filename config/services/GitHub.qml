pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Public GitHub contribution calendar of Settings.githubUser (no token, no API): the HTML
// fragment https://github.com/users/<user>/contributions?from=YYYY-01-01&to=YYYY-12-31,
// parsed with regular expressions:
//   <td … data-date="2026-01-05" id="contribution-day-component-1-0" data-level="2" class="ContributionCalendar-day">
//   <tool-tip for="contribution-day-component-1-0" …>12 contributions on January 5th.</tool-tip>
//   <h2 id="js-contribution-activity-description">1,879 contributions in 2026</h2>
// (older markup with <span class="sr-only"> inside the <td> is understood too). If GitHub
// stops sending counts, levels (0–4) are still shown and `total` sums what is known.
//
// Cached per user and year in ~/.local/state/hyprshell/github-<user>-<year>.json; the
// current year is refreshed every 6 h (and on demand), past years only when asked.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")

    readonly property string user: String(Settings.githubUser || "").trim()
    readonly property int currentYear: new Date().getFullYear()
    property int year: root.currentYear

    // Parsed data of user/year: { "YYYY-MM-DD": { l: level 0–4, c: count or -1 } }
    property var days: ({})
    property int total: -1          // from the page header, -1 = unknown
    property real fetchedAt: 0
    property bool loading: false
    property string error: ""
    readonly property string key: root.user + "/" + root.year

    // Grid of the year, weeks start on Monday: [{ date, col, row, level, count, future }]
    readonly property var cells: root.buildCells(root.year, root.days)
    readonly property int columns: root.cells.length > 0 ? root.cells[root.cells.length - 1].col + 1 : 53
    // Contributions per week column (for the sparkline); levels stand in when counts are unknown.
    readonly property var weekly: {
        const w = new Array(root.columns).fill(0);
        for (const c of root.cells) w[c.col] += c.count >= 0 ? c.count : c.level;
        return w;
    }
    readonly property bool hasCounts: root.cells.some(c => c.count > 0)
    readonly property int sum: root.cells.reduce((a, c) => a + Math.max(0, c.count), 0)
    readonly property int displayTotal: root.total >= 0 ? root.total : root.sum

    function cacheFile(user: string, year: int): string {
        return root.stateHome + "/hyprshell/github-" + user.replace(/[^A-Za-z0-9_.-]/g, "_") + "-" + year + ".json";
    }

    function pad2(n: int): string { return n < 10 ? "0" + n : "" + n }

    function buildCells(year: int, days): var {
        const start = Date.UTC(year, 0, 1);
        const n = (Date.UTC(year + 1, 0, 1) - start) / 86400000;
        const offset = (new Date(start).getUTCDay() + 6) % 7;   // Monday = 0
        const today = new Date();
        const todayKey = today.getFullYear() + "-" + root.pad2(today.getMonth() + 1) + "-" + root.pad2(today.getDate());
        const out = [];
        for (let i = 0; i < n; i++) {
            const d = new Date(start + i * 86400000);
            const k = d.getUTCFullYear() + "-" + root.pad2(d.getUTCMonth() + 1) + "-" + root.pad2(d.getUTCDate());
            const v = days ? days[k] : undefined;
            const idx = offset + i;
            out.push({
                date: k, month: d.getUTCMonth(), day: d.getUTCDate(),
                col: Math.floor(idx / 7), row: idx % 7,
                level: v ? v.l : 0, count: v ? v.c : (k > todayKey ? 0 : -1),
                future: k > todayKey
            });
        }
        return out;
    }

    // Polish plural: 1 commit, 2–4 commity (not 12–14), else commitów.
    function plural(n: int): string {
        if (n === 1) return "commit";
        const d = n % 10, h = n % 100;
        if (d >= 2 && d <= 4 && (h < 12 || h > 14)) return "commity";
        return "commitów";
    }
    readonly property var monthsShort: ["sty", "lut", "mar", "kwi", "maj", "cze", "lip", "sie", "wrz", "paź", "lis", "gru"]

    function parse(html: string): var {
        const attr = (tag, name) => {
            const m = new RegExp("\\b" + name + "=\"([^\"]*)\"").exec(tag);
            return m ? m[1] : "";
        };
        const num = s => {
            const x = /^\s*(No|[\d,]+)\s+contributions?/i.exec(s);
            return x ? (x[1].toLowerCase() === "no" ? 0 : parseInt(x[1].replace(/,/g, ""), 10)) : -1;
        };
        const counts = {};
        const tipRe = /<tool-tip\b([^>]*)>([^<]*)<\/tool-tip>/g;
        let m;
        while ((m = tipRe.exec(html)) !== null) {
            const f = attr(m[1], "for");
            if (f) counts[f] = num(m[2]);
        }
        const days = {};
        let found = 0;
        const tdRe = /<td\b([^>]*\bContributionCalendar-day\b[^>]*)>([\s\S]*?)<\/td>/g;
        while ((m = tdRe.exec(html)) !== null) {
            const a = m[1];
            const date = attr(a, "data-date");
            if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) continue;
            const level = parseInt(attr(a, "data-level") || "0", 10) || 0;
            const id = attr(a, "id");
            let count = (id !== "" && counts[id] !== undefined) ? counts[id] : -1;
            if (count < 0) count = num(m[2].replace(/<[^>]*>/g, ""));
            days[date] = { l: level, c: count };
            found++;
        }
        const t = /([\d,]+)\s+contributions?\s+in\s+(?:\d{4}|the last year)/i.exec(html.replace(/\s+/g, " "));
        return { days: days, found: found, total: t ? parseInt(t[1].replace(/,/g, ""), 10) : -1 };
    }

    function refresh(): void { root.fetch(true) }

    function fetch(force: bool): void {
        if (root.user === "") return;
        const user = root.user, year = root.year, key = root.key;
        if (root.loading && root._inflight === key) return;
        root._inflight = key;
        root.loading = true;
        root.error = "";
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (root._inflight === key) { root.loading = false; root._inflight = ""; }
            if (root.key !== key) return;               // user / year changed meanwhile
            if (xhr.status === 200) {
                const r = root.parse(xhr.responseText);
                if (r.found === 0) { root.error = "Nie rozpoznano odpowiedzi GitHuba"; return; }
                root.days = r.days;
                root.total = r.total;
                root.fetchedAt = Date.now();
                cache.setText(JSON.stringify({ user: user, year: year, fetched: root.fetchedAt, total: r.total, days: r.days }));
            } else if (xhr.status === 404) {
                root.error = "Nie ma użytkownika „" + user + "”";
            } else {
                root.error = xhr.status === 0 ? "Brak połączenia z GitHubem" : "GitHub: błąd " + xhr.status;
            }
        };
        xhr.open("GET", "https://github.com/users/" + encodeURIComponent(user)
                 + "/contributions?from=" + year + "-01-01&to=" + year + "-12-31");
        xhr.setRequestHeader("Accept", "text/html");
        xhr.send();
    }
    property string _inflight: ""

    function stale(): bool {
        if (root.fetchedAt <= 0) return true;
        // Past years are final; the current one goes stale after 6 h.
        return root.year >= root.currentYear && Date.now() - root.fetchedAt > 6 * 3600000;
    }

    onKeyChanged: {
        root.days = ({});
        root.total = -1;
        root.fetchedAt = 0;
        root.error = "";
    }

    FileView {
        id: cache
        path: root.user !== "" ? root.cacheFile(root.user, root.year) : ""
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(cache.text());
                if (j.user === root.user && j.year === root.year) {
                    root.days = j.days || {};
                    root.total = j.total ?? -1;
                    root.fetchedAt = j.fetched || 0;
                }
            } catch (e) {}
            if (root.stale()) root.fetch(false);
        }
        onLoadFailed: error => root.fetch(false)
    }

    // Every 6 h, plus a check when the machine wakes up (timers drift during suspend).
    Timer {
        interval: 15 * 60000
        repeat: true
        running: root.user !== ""
        onTriggered: if (root.stale() && !root.loading) root.fetch(false)
    }

    IpcHandler {
        target: "github"
        function refresh(): void { root.refresh() }
        function setYear(year: int): void { root.year = year }
        function setUser(user: string): void { Settings.githubUser = user }
    }
}
