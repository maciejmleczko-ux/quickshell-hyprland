pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Current weather + 3-day forecast from Open-Meteo (https://open-meteo.com, free, no API key).
//
// Location:
//   Settings.weatherCity set   → Open-Meteo geocoding (geocoding-api.open-meteo.com, language=pl)
//   Settings.weatherCity empty → approximate location from the public IP:
//                                GeoJS (https://get.geojs.io/v1/ip/geo.json, HTTPS, no key),
//                                fallback ipapi.co (https://ipapi.co/json/, HTTPS, no key, rate limited).
//                                Both services see your IP address; set weatherCity to avoid that.
// Refreshed every 15 min (sooner after an error); the last good result is cached in
// $XDG_STATE_HOME/hyprshell/weather.json and shown at startup until the first refresh.
// Requests use QML's XMLHttpRequest (Qt's network stack, HTTPS via Qt's TLS backend).
Singleton {
    id: root

    readonly property bool enabled: Settings.weatherEnabled
    readonly property bool imperial: Settings.weatherUnits === "imperial"
    readonly property string unit: root.imperial ? "°F" : "°C"

    // ── Result ──────────────────────────────────────────────
    property bool ok: false          // there is data to show (fresh or from the cache)
    property bool loading: false
    property string error: ""        // last error ("" = none)
    property real temp: 0
    property int code: -1            // WMO weather code
    property bool isDay: true
    property real tempMin: 0
    property real tempMax: 0
    property string location: ""
    property var days: []            // [{ date, dayName, code, glyph, max, min }] – today first
    property real updatedAt: 0       // ms since epoch

    readonly property string glyph: root.glyphFor(root.code, root.isDay)
    readonly property string description: root.describe(root.code)
    // "9.2°C" (bar), "9°" (compact)
    readonly property string tempText: root.ok ? root.temp.toFixed(1) + root.unit : ""
    readonly property string tempShort: root.ok ? Math.round(root.temp) + "°" : ""

    // Asks the island on the focused monitor to open / close the weather card.
    signal cardToggleRequested()

    // Resolved coordinates (reset when the city or units change).
    property real lat: NaN
    property real lon: NaN
    property string resolvedFor: "\u0000"   // weatherCity the coordinates belong to

    function refresh(): void {
        if (!root.enabled || root.loading) return;
        root.loading = true;
        watchdog.restart();
        const city = (Settings.weatherCity ?? "").trim();
        if (city === root.resolvedFor && !isNaN(root.lat)) { root.fetchForecast(); return; }
        if (city !== "") root.geocode(city);
        else root.locateByIp(0);
    }

    // ── HTTP ────────────────────────────────────────────────
    function get(url: string, done: var): void {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status >= 200 && xhr.status < 300) {
                let json = null;
                try { json = JSON.parse(xhr.responseText); } catch (e) { done(null, "niepoprawna odpowiedź"); return; }
                done(json, "");
            } else {
                done(null, xhr.status > 0 ? "HTTP " + xhr.status : "brak połączenia");
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function fail(msg: string): void {
        root.loading = false;
        watchdog.stop();
        root.error = msg;
        console.warn("[weather]", msg);
        // Retry sooner than the normal 15 min.
        retry.interval = Math.min(retry.interval * 2, 15 * 60 * 1000);
        retry.restart();
    }

    function geocode(city: string): void {
        const url = "https://geocoding-api.open-meteo.com/v1/search?count=1&language=pl&format=json&name="
            + encodeURIComponent(city);
        root.get(url, (json, err) => {
            if (err) { root.fail("geokodowanie: " + err); return; }
            const r = json?.results?.[0];
            if (!r) { root.fail("nie znaleziono miasta „" + city + "”"); return; }
            root.lat = r.latitude;
            root.lon = r.longitude;
            root.location = r.name || city;
            root.resolvedFor = city;
            root.fetchForecast();
        });
    }

    readonly property var ipProviders: [
        { url: "https://get.geojs.io/v1/ip/geo.json", lat: "latitude", lon: "longitude", city: "city" },
        { url: "https://ipapi.co/json/", lat: "latitude", lon: "longitude", city: "city" }
    ]
    function locateByIp(i: int): void {
        if (i >= root.ipProviders.length) { root.fail("nie udało się ustalić lokalizacji (ustaw weatherCity)"); return; }
        const p = root.ipProviders[i];
        root.get(p.url, (json, err) => {
            const la = parseFloat(json?.[p.lat]);
            const lo = parseFloat(json?.[p.lon]);
            if (err || isNaN(la) || isNaN(lo)) { root.locateByIp(i + 1); return; }
            root.lat = la;
            root.lon = lo;
            root.location = json[p.city] || "";
            root.resolvedFor = "";
            root.fetchForecast();
        });
    }

    function fetchForecast(): void {
        const url = "https://api.open-meteo.com/v1/forecast"
            + "?latitude=" + root.lat.toFixed(4) + "&longitude=" + root.lon.toFixed(4)
            + "&current=temperature_2m,weather_code,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min,weather_code"
            + "&timezone=auto&forecast_days=4"
            + (root.imperial ? "&temperature_unit=fahrenheit" : "");
        root.get(url, (json, err) => {
            if (err || !json?.current) { root.fail("prognoza: " + (err || "brak danych")); return; }
            root.apply(root.parse(json));
            root.loading = false;
            watchdog.stop();
            root.error = "";
            retry.interval = 60 * 1000;
            retry.stop();
            cache.setText(JSON.stringify(root.snapshot()));
        });
    }

    function parse(json: var): var {
        const d = json.daily ?? {};
        const days = [];
        const n = (d.time ?? []).length;
        for (let i = 0; i < n; i++) {
            days.push({
                date: d.time[i],
                code: d.weather_code?.[i] ?? -1,
                max: d.temperature_2m_max?.[i] ?? 0,
                min: d.temperature_2m_min?.[i] ?? 0
            });
        }
        return {
            temp: json.current.temperature_2m ?? 0,
            code: json.current.weather_code ?? -1,
            isDay: (json.current.is_day ?? 1) === 1,
            days: days,
            location: root.location,
            imperial: root.imperial,
            city: root.resolvedFor,
            updatedAt: Date.now()
        };
    }

    function apply(s: var): void {
        root.temp = s.temp;
        root.code = s.code;
        root.isDay = s.isDay;
        root.location = s.location ?? "";
        root.days = (s.days ?? []).map(x => ({
            date: x.date,
            dayName: root.dayName(x.date),
            code: x.code,
            glyph: root.glyphFor(x.code, true),
            max: x.max,
            min: x.min
        }));
        root.tempMax = root.days.length > 0 ? root.days[0].max : s.temp;
        root.tempMin = root.days.length > 0 ? root.days[0].min : s.temp;
        root.updatedAt = s.updatedAt ?? Date.now();
        root.ok = true;
    }

    function snapshot(): var {
        return {
            temp: root.temp, code: root.code, isDay: root.isDay, location: root.location,
            days: root.days.map(x => ({ date: x.date, code: x.code, max: x.max, min: x.min })),
            imperial: root.imperial, city: root.resolvedFor, updatedAt: root.updatedAt
        };
    }

    // "2026-12-19" → "Dziś" / "Jutro" / "Pon" …
    function dayName(iso: string): string {
        const parts = (iso ?? "").split("-").map(Number);
        if (parts.length !== 3) return "";
        const day = new Date(parts[0], parts[1] - 1, parts[2]);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const diff = Math.round((day - today) / 86400000);
        if (diff === 0) return "Dziś";
        if (diff === 1) return "Jutro";
        return ["Nd", "Pn", "Wt", "Śr", "Cz", "Pt", "So"][day.getDay()];
    }

    // ── WMO weather codes → Nerd Font (Material Design) glyph / Polish description ─────
    function glyphFor(c: int, day: bool): string {
        let cp;
        if (c === 0 || c === 1) cp = day ? 0xF0599 : 0xF0594;          // weather-sunny / weather-night
        else if (c === 2) cp = day ? 0xF0595 : 0xF0F31;                // partly-cloudy / night-partly-cloudy
        else if (c === 3) cp = 0xF0590;                                // cloudy
        else if (c === 45 || c === 48) cp = 0xF0591;                   // fog
        else if (c >= 51 && c <= 55) cp = 0xF0597;                     // rainy (drizzle)
        else if (c === 56 || c === 57 || c === 66 || c === 67) cp = 0xF067F; // snowy-rainy (freezing)
        else if (c === 61 || c === 63 || c === 80 || c === 81) cp = 0xF0597; // rainy
        else if (c === 65 || c === 82) cp = 0xF0596;                   // pouring
        else if (c === 71 || c === 73 || c === 77 || c === 85) cp = 0xF0598; // snowy
        else if (c === 75 || c === 86) cp = 0xF0F36;                   // snowy-heavy
        else if (c === 95) cp = 0xF067E;                               // lightning-rainy
        else if (c === 96 || c === 99) cp = 0xF0592;                   // hail
        else cp = 0xF0590;
        return String.fromCodePoint(cp);
    }
    function describe(c: int): string {
        switch (c) {
        case 0: return "Bezchmurnie";
        case 1: return "Przeważnie pogodnie";
        case 2: return "Częściowe zachmurzenie";
        case 3: return "Pochmurno";
        case 45: return "Mgła";
        case 48: return "Mgła osadzająca szadź";
        case 51: return "Lekka mżawka";
        case 53: return "Mżawka";
        case 55: return "Gęsta mżawka";
        case 56: case 57: return "Marznąca mżawka";
        case 61: return "Lekki deszcz";
        case 63: return "Deszcz";
        case 65: return "Ulewny deszcz";
        case 66: case 67: return "Marznący deszcz";
        case 71: return "Lekki śnieg";
        case 73: return "Śnieg";
        case 75: return "Intensywny śnieg";
        case 77: return "Ziarna śniegu";
        case 80: return "Przelotny deszcz";
        case 81: return "Przelotne opady";
        case 82: return "Gwałtowne ulewy";
        case 85: case 86: return "Przelotny śnieg";
        case 95: return "Burza";
        case 96: case 99: return "Burza z gradem";
        default: return c < 0 ? "" : "Nieznana pogoda";
        }
    }

    // ── Timers ──────────────────────────────────────────────
    Timer {
        interval: 15 * 60 * 1000
        running: root.enabled
        repeat: true
        onTriggered: root.refresh()
    }
    Timer {
        id: retry
        interval: 60 * 1000
        onTriggered: root.refresh()
    }
    // A request that never finishes (no network) must not block the next refresh.
    Timer {
        id: watchdog
        interval: 30 * 1000
        onTriggered: if (root.loading) root.fail("przekroczono czas oczekiwania")
    }
    // City / units changed (or settings finished loading): re-resolve, debounced while typing.
    Timer {
        id: settle
        interval: 1500
        onTriggered: {
            root.lat = NaN;
            root.resolvedFor = "\u0000";
            root.loading = false;
            root.refresh();
        }
    }
    Connections {
        target: Settings
        function onWeatherCityChanged() { settle.restart() }
        function onWeatherUnitsChanged() { settle.restart() }
        function onWeatherEnabledChanged() { if (Settings.weatherEnabled) settle.restart() }
        function onReadyChanged() { if (Settings.ready) settle.restart() }
    }
    Component.onCompleted: if (Settings.ready) settle.restart()

    // qs -c hyprshell ipc call weather <refresh|toggle|status>
    IpcHandler {
        target: "weather"
        function refresh(): void { root.loading = false; root.refresh() }
        function toggle(): void { root.cardToggleRequested() }
        function status(): string {
            return root.ok ? root.location + ": " + root.tempText + ", " + root.description
                           : "brak danych" + (root.error ? " (" + root.error + ")" : "");
        }
    }

    // ── Cache ───────────────────────────────────────────────
    FileView {
        id: cache
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/hyprshell/weather.json"
        printErrors: false
        onLoaded: {
            if (root.ok) return;
            try {
                const s = JSON.parse(cache.text());
                // Only if it was fetched for the same place and units.
                if (s && s.imperial === root.imperial && (s.city ?? "") === (Settings.weatherCity ?? "").trim())
                    root.apply(s);
            } catch (e) {}
        }
    }
}
