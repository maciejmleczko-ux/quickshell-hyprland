pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/media/parse.js" as Parse

// Lyrics of the current track (Media.active), synced when possible.
//
// Lookup order on every track change:
//   1. a file picked by hand for this track (loadFile(), also saved to the cache),
//   2. local .lrc files: ~/Music/Lyrics/ (and ~/Muzyka/Lyrics/) "<artist> - <title>.lrc"
//      or "<title>.lrc", and next to a local track ("song.flac" → "song.lrc"),
//   3. the cache: ~/.cache/hyprshell/lyrics/<artist> - <title>.lrc,
//   4. LRCLIB (https://lrclib.net, no API key) – only when Settings.lyricsEnabled, because
//      it sends the artist, title, album and duration to lrclib.net. Results are cached.
//
// `lines` = [{ t, text }] (t in seconds, -1 for unsynced lyrics), `currentIndex` follows
// Media.position (+ `offset`, adjustable from the panel with [ and ]).
Singleton {
    id: root

    // idle | loading | ready | notFound | instrumental | disabled | error
    property string status: "idle"
    property bool synced: false
    property var lines: []
    // lrclib | cache | local | file
    property string source: ""
    property string sourcePath: ""
    // Manual timing correction in seconds (+ = lyrics later). Reset on track change.
    property real offset: 0

    // Lookups only happen while something shows the lyrics (the media panel):
    // acquire() / release() in pairs. A track change while nobody looks is picked up on
    // the next acquire().
    property int consumers: 0
    function acquire(): void { root.consumers++; if (Media.trackKey !== root._key) debounce.restart() }
    function release(): void { root.consumers = Math.max(0, root.consumers - 1) }

    readonly property int currentIndex: root.synced ? Parse.lineIndexAt(root.lines, Media.position - root.offset) : -1

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (root.home + "/.cache")) + "/hyprshell/lyrics"
    readonly property var lyricsDirs: [root.home + "/Music/Lyrics", root.home + "/Muzyka/Lyrics"]
    readonly property string api: "https://lrclib.net/api"

    // trackKey → true for tracks LRCLIB had nothing for (this session only).
    property var _misses: ({})
    // trackKey → path picked with loadFile() (this session; the content is cached anyway).
    property var _manual: ({})
    property int _token: 0
    property string _key: ""

    function cachePathFor(artist: string, title: string): string {
        return root.cacheDir + "/" + Parse.cacheKey(artist, title) + ".lrc";
    }

    function _apply(text: string, source: string, path: string): bool {
        const r = Parse.parseLrc(text);
        if (r.lines.length === 0) return false;
        root.lines = r.lines;
        root.synced = r.synced;
        root.source = source;
        root.sourcePath = path;
        root.status = "ready";
        return true;
    }

    function _clear(status: string): void {
        root.lines = [];
        root.synced = false;
        root.source = "";
        root.sourcePath = "";
        root.status = status;
    }

    // Reload for the current track. `bypassCache` skips local files and the cache.
    function refresh(bypassCache: bool): void {
        root._token++;
        root._key = Media.trackKey;
        root.offset = 0;
        if (!Media.hasPlayer || (Media.active?.trackTitle ?? "") === "") { root._clear("idle"); return; }
        root._clear("loading");

        const artist = Media.artist, title = Media.active.trackTitle;
        const cands = [];
        if (root._manual[root._key]) cands.push(root._manual[root._key]);
        if (!bypassCache) {
            const name = Parse.cacheKey(artist, title);
            const bare = Parse.cacheKey("", title);
            for (const d of root.lyricsDirs) {
                cands.push(d + "/" + name + ".lrc");
                cands.push(d + "/" + bare + ".lrc");
            }
            const local = Parse.localPathFromUrl(Media.trackUrl);
            if (local !== "") {
                const dir = local.replace(/\/[^\/]*$/, "");
                cands.push(local.replace(/\.[^.\/]+$/, "") + ".lrc");
                cands.push(dir + "/" + name + ".lrc");
            }
            cands.push(root.cachePathFor(artist, title));
        }
        reader.read(cands, root._token, false);
    }

    // Lyrics from a file picked by hand (.lrc or plain text) for the current track.
    // The content is also written to the cache, so it survives a restart.
    function loadFile(path: string): void {
        let p = (path || "").trim();
        if (p.startsWith("file://")) p = Parse.localPathFromUrl(p);
        if (p.startsWith("~/")) p = root.home + p.slice(1);
        if (p === "" || !Media.hasPlayer) return;
        const m = Object.assign({}, root._manual);
        m[Media.trackKey] = p;
        root._manual = m;
        root._token++;
        root._key = Media.trackKey;
        root._clear("loading");
        reader.read([p], root._token, true);
    }

    function nudge(delta: real): void { root.offset = Math.round((root.offset + delta) * 100) / 100 }

    function _fetch(token: int): void {
        if (!Settings.lyricsEnabled) { root._clear("disabled"); return; }
        if (root._misses[root._key]) { root._clear("notFound"); return; }
        const artist = Media.artist, title = Media.active?.trackTitle ?? "", album = Media.album;
        const dur = Math.round(Media.length);
        let url = root.api + "/get?artist_name=" + encodeURIComponent(artist)
            + "&track_name=" + encodeURIComponent(title);
        if (album !== "") url += "&album_name=" + encodeURIComponent(album);
        if (dur >= 1 && dur <= 3600) url += "&duration=" + dur;
        if (artist === "") { root._search(token, title, "", dur); return; }
        root._get(url, token, (code, body) => {
            if (code === 200 && body && root._accept(body, artist, title)) return;
            root._search(token, title, artist, dur);
        });
    }

    function _search(token: int, title: string, artist: string, dur: int): void {
        let url = root.api + "/search?track_name=" + encodeURIComponent(title);
        if (artist !== "") url += "&artist_name=" + encodeURIComponent(artist);
        root._get(url, token, (code, body) => {
            if (code === 200 && Array.isArray(body) && root._pick(body, dur, artist, title)) return;
            // Last resort: free-text query.
            const q = (artist + " " + title).trim();
            root._get(root.api + "/search?q=" + encodeURIComponent(q), token, (code2, body2) => {
                if (code2 === 200 && Array.isArray(body2) && root._pick(body2, dur, artist, title)) return;
                if (code2 === 0 && code === 0) { root._clear("error"); return; }
                const m = Object.assign({}, root._misses);
                m[root._key] = true;
                root._misses = m;
                root._clear("notFound");
            });
        });
    }

    // Best search hit: synced lyrics with the closest duration (±4 s), else any synced,
    // else plain lyrics.
    function _pick(list: var, dur: int, artist: string, title: string): bool {
        if (list.length === 0) return false;
        const near = r => !(dur > 0) || !(r.duration > 0) || Math.abs(r.duration - dur) <= 4;
        const best = list.find(r => r.syncedLyrics && near(r))
            ?? list.find(r => r.syncedLyrics)
            ?? list.find(r => r.plainLyrics && near(r))
            ?? list.find(r => r.plainLyrics)
            ?? list.find(r => r.instrumental);
        return best ? root._accept(best, artist, title) : false;
    }

    function _accept(rec: var, artist: string, title: string): bool {
        if (rec.instrumental && !rec.syncedLyrics && !rec.plainLyrics) { root._clear("instrumental"); return true; }
        const text = rec.syncedLyrics || rec.plainLyrics || "";
        if (text === "" || !root._apply(text, "lrclib", "")) return false;
        writer.save(root.cachePathFor(artist, title), text);
        return true;
    }

    function _get(url: string, token: int, done: var): void {
        const xhr = new XMLHttpRequest();
        let finished = false;
        const timer = Qt.createQmlObject("import QtQuick; Timer { interval: 10000 }", root);
        timer.triggered.connect(() => { if (!finished) { finished = true; xhr.abort(); timer.destroy(); if (token === root._token) done(0, null); } });
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || finished) return;
            finished = true;
            timer.destroy();
            if (token !== root._token) return; // the track changed meanwhile
            let body = null;
            try { body = JSON.parse(xhr.responseText); } catch (e) { body = null; }
            done(xhr.status, body);
        };
        xhr.open("GET", url);
        xhr.setRequestHeader("Lrclib-Client", "hyprshell (Quickshell)");
        xhr.send();
        timer.start();
    }

    // Prints the first readable, non-empty candidate as "<path>\n<content>".
    Process {
        id: reader
        property int token: 0
        property bool manual: false
        function read(paths: var, token: int, manual: bool): void {
            reader.token = token;
            reader.manual = manual === true;
            reader.exec(["sh", "-c",
                "for f; do if [ -r \"$f\" ] && [ -s \"$f\" ]; then printf '%s\\n' \"$f\"; exec cat -- \"$f\"; fi; done; exit 1",
                "sh"].concat(paths));
        }
        stdout: StdioCollector {
            id: readOut
            onStreamFinished: {
                if (reader.token !== root._token) return;
                const t = readOut.text;
                const nl = t.indexOf("\n");
                if (nl > 0) {
                    const path = t.slice(0, nl);
                    const body = t.slice(nl + 1);
                    const src = reader.manual ? "file" : (path.startsWith(root.cacheDir + "/") ? "cache" : "local");
                    if (root._apply(body, src, path)) {
                        if (reader.manual) writer.save(root.cachePathFor(Media.artist, Media.active?.trackTitle ?? ""), body);
                        return;
                    }
                }
                if (reader.manual) { root._clear("error"); return; }
                root._fetch(reader.token);
            }
        }
    }

    // Writes one cache file (directory created on demand). Queue: saves never overlap.
    Process {
        id: writer
        property var queue: []
        function save(path: string, text: string): void {
            writer.queue = writer.queue.concat([[path, text]]);
            if (!writer.running) writer.next();
        }
        function next(): void {
            if (writer.queue.length === 0) return;
            const job = writer.queue[0];
            writer.queue = writer.queue.slice(1);
            writer.exec(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", job[0], job[1]]);
        }
        onExited: Qt.callLater(writer.next)
    }

    // Debounced: players emit title / artist / album one after another.
    Timer {
        id: debounce
        interval: 350
        onTriggered: if (root.consumers > 0 && Media.trackKey !== root._key) root.refresh(false)
    }
    Connections {
        target: Media
        function onTrackKeyChanged() { debounce.restart() }
    }
    Connections {
        target: Settings
        function onLyricsEnabledChanged() { if (root.status === "disabled" || root.status === "ready") root.refresh(false) }
    }

    IpcHandler {
        target: "lyrics"
        function reload(): void { root.refresh(true) }
        function load(path: string): void { root.loadFile(path) }
        function status(): string { return root.status + (root.source !== "" ? " (" + root.source + ")" : "") }
        function current(): string { return root.currentIndex >= 0 ? root.lines[root.currentIndex].text : "" }
    }
}
