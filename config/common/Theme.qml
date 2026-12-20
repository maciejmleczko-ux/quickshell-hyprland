pragma Singleton
import QtQuick
import Quickshell
import "../services"

// Central colours, sizes and fonts.
//
// The colours come from the active colour theme (services/ThemeService.qml, themes/*.json):
// ThemeService replaces `colors` and every colour below follows it with a short crossfade.
// To restyle permanently, add your own theme JSON (see README → "Motywy") instead of editing
// the colours here – the values in `colors` are only the startup default (Catppuccin Mocha).
Singleton {
    id: root

    // Name shown by the welcome, the logo (common/Logo.qml) and "O programie".
    readonly property string shellName: "luashell"

    // Active palette: { bg, bgAlt, surface, surfaceHi, fg, fgDim, accent, accentAlt,
    // good, warn, bad, islandBg?, scrim? } plus `dark` (bool). Set by ThemeService.
    property var colors: ({
        dark: true,
        bg: "#1e1e2e", bgAlt: "#181825", surface: "#313244", surfaceHi: "#45475a",
        fg: "#cdd6f4", fgDim: "#a6adc8", accent: "#89b4fa", accentAlt: "#cba6f7",
        good: "#a6e3a1", warn: "#f9e2af", bad: "#f38ba8", islandBg: "#000000"
    })

    // True for dark themes (light text on dark surfaces).
    readonly property bool dark: root.colors.dark !== false

    // Palette
    property color bg:        root.colors.bg        ?? "#1e1e2e"
    property color bgAlt:     root.colors.bgAlt     ?? "#181825"
    property color surface:   root.colors.surface   ?? "#313244"
    property color surfaceHi: root.colors.surfaceHi ?? "#45475a"
    property color fg:        root.colors.fg        ?? "#cdd6f4"
    property color fgDim:     root.colors.fgDim     ?? "#a6adc8"
    property color accent:    root.colors.accent    ?? "#89b4fa"
    property color accentAlt: root.colors.accentAlt ?? "#cba6f7"
    property color good:      root.colors.good      ?? "#a6e3a1"
    property color warn:      root.colors.warn      ?? "#f9e2af"
    property color bad:       root.colors.bad       ?? "#f38ba8"
    // Dynamic Island pill. Black in dark themes; light themes use a light pill so that
    // Theme.fg text stays readable on it.
    property color islandBg:  root.colors.islandBg  ?? (root.dark ? "#000000" : root.colors.bgAlt ?? "#e6e9ef")
    // Dimming layer behind overlays (used with an alpha, e.g. Qt.rgba(scrim.r, scrim.g, scrim.b, 0.45)).
    property color scrim:     root.colors.scrim     ?? (root.dark ? "#000000" : "#2c2f3f")

    // Theme switch crossfade (ThemeService sets `instant` for the palette restored at startup)
    readonly property int colorAnimMs: 400
    property bool instant: false

    Behavior on bg        { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on bgAlt     { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on surface   { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on surfaceHi { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on fg        { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on fgDim     { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on accent    { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on accentAlt { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on good      { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on warn      { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on bad       { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on islandBg  { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }
    Behavior on scrim     { ColorAnimation { duration: root.instant ? 0 : root.colorAnimMs; easing.type: Easing.InOutQuad } }

    // UI scale: multiplies every size and font below (and the overlays that use them).
    // HiDPI is Hyprland's job (`scale` in the monitor rule); uiScale is only for fine-tuning,
    // e.g. 1.15 for slightly bigger text. Set it in the settings panel (SUPER + ,), which
    // stores Settings.uiScale, or force it from the environment (wins over the panel):
    //   env = LUASHELL_UI_SCALE,1.15    (hyprland.conf; restart qs)  – see README.
    // Every size is a binding over px(), which reads uiScale, so a change rescales live.
    // env("LUASHELL_X") – falls back to the deprecated HYPRSHELL_X (name before 0.5.0).
    function env(name: string): var {
        const v = Quickshell.env(name);
        if (v !== undefined && v !== null && String(v) !== "") return v;
        return Quickshell.env(name.replace(/^LUASHELL_/, "HYPRSHELL_"));
    }
    readonly property real envUiScale: {
        const v = parseFloat(root.env("LUASHELL_UI_SCALE") ?? "");
        return isNaN(v) ? 0 : Math.max(0.5, Math.min(3.0, v));
    }
    readonly property bool uiScaleFromEnv: root.envUiScale > 0
    readonly property real uiScale: {
        if (root.uiScaleFromEnv) return root.envUiScale;
        const v = Number(Settings.uiScale);
        return isFinite(v) && v > 0 ? Math.max(0.5, Math.min(3.0, v)) : 1.0;
    }
    function px(v: real): int { return Math.round(v * root.uiScale) }

    // Font scale (Settings.fontScale, 0.8 … 1.5): on top of uiScale, for text only. Font sizes
    // go through fontPx() – the fontSize* tokens below and the few literal sizes in modules.
    readonly property real fontScale: {
        const v = Number(Settings.fontScale);
        return isFinite(v) && v > 0 ? Math.max(0.5, Math.min(2.0, v)) : 1.0;
    }
    function fontPx(v: real): int { return Math.round(v * root.uiScale * root.fontScale) }

    // ── Accessibility switches (environment, read at startup; restart qs) ──────────
    //   env = LUASHELL_REDUCE_MOTION,1         springs → short cross-fades, no scale / slide
    //   env = LUASHELL_REDUCE_TRANSPARENCY,1   glass panels almost opaque (alpha 0.97)
    // The low performance mode (Settings.performanceMode, services/Performance.qml) turns
    // both on as well, live.
    function envFlag(name: string): bool {
        const v = (root.env(name) ?? "").toString().trim().toLowerCase();
        return v !== "" && v !== "0" && v !== "false" && v !== "no" && v !== "off";
    }
    readonly property bool envReduceMotion: root.envFlag("LUASHELL_REDUCE_MOTION")
    readonly property bool envReduceTransparency: root.envFlag("LUASHELL_REDUCE_TRANSPARENCY")
    readonly property bool reduceMotion: root.envReduceMotion || Performance.reduceMotion
    readonly property bool reduceTransparency: root.envReduceTransparency || Performance.reduceTransparency
    // Performance knobs (services/Performance.qml): glass shadows (GlassPanel) and the decode
    // height of the wallpaper carousel thumbnails (CarouselCard + the picker's apply morph –
    // both must use the same value, so the morph gets the thumbnail from the pixmap cache).
    readonly property bool shadows: Performance.shadows
    readonly property int thumbHeight: Performance.thumbHeight

    // ── Geometry ────────────────────────────────────────────
    // Bar style (Settings.barStyle): "flat" = edge-to-edge bar, "island" = floating pill.
    // (Settings must never import Theme – common/ imports services/ only for this.)
    readonly property bool barFlat: (Settings.barStyle ?? "island") === "flat"
    readonly property bool barAtBottom: Settings.barPosition === "bottom"
    // Grows with the font scale, so bigger bar text still fits.
    readonly property int barHeight: (root.barFlat ? root.px(32) : root.px(34))
        + Math.max(0, root.fontSizeLarge - root.px(16))
    // Gap between the screen edge and the island pill (IslandWindow); 0 for the flat bar,
    // which touches the edge. Overlays use it (with barHeight) to find the bar: they grow
    // out of its inner edge.
    readonly property int islandTop: root.barFlat ? 0 : 6
    // Distance from the bar's screen edge to its inner edge (top or bottom of the screen,
    // see barAtBottom).
    readonly property int islandBottom: root.islandTop + root.barHeight
    // Top of the area where the top-anchored overlays (launcher, appearance panel) start:
    // below the bar when it is at the top, near the screen's top edge when it is at the bottom.
    readonly property int overlayTop: root.barAtBottom ? 0 : root.islandBottom
    readonly property int gap: root.px(8)
    readonly property int padding: root.px(10)
    // Inner padding of the big glass surfaces (launcher, appearance panel, cheat sheet …).
    readonly property int panelPadding: root.px(12)

    // Corner radii. Nested shapes are concentric: an element inset by `p` inside a surface
    // of radius R gets R − p (concentric()), so the gap between the two curves stays even.
    // With Settings.shellRoundingFollow the three radii follow the window rounding
    // (Settings.windowRounding r: 2.2·r / 1.4·r / 0.8·r – r = 10 gives the defaults 22/14/8).
    readonly property bool roundingFollows: Settings.shellRoundingFollow === true
    readonly property real followR: Math.max(0, Math.min(30, Number(Settings.windowRounding) || 0))
    readonly property int radiusLarge: root.px(root.roundingFollows ? Math.min(34, 2.2 * root.followR) : 22) // big surfaces (launcher, panels, sheets)
    readonly property int radius: root.px(root.roundingFollows ? Math.min(22, 1.4 * root.followR) : 14)       // cards, tiles, notification cards
    readonly property int radiusSmall: root.px(root.roundingFollows ? Math.min(12, 0.8 * root.followR) : 8)   // chips, keycaps, small buttons
    function concentric(outer: real, inset: real): int {
        return Math.max(root.px(4), Math.round(outer - inset));
    }

    // ── Materials ───────────────────────────────────────────
    // Glass: the big surfaces are Theme.bg at ~78 % alpha. Hyprland blurs what is behind
    // them (layer rules in hypr/luashell.conf / .lua, blur + ignore_alpha), a 1 px highlight
    // reads as light on the edge of the material and a large soft shadow lifts it.
    // The island stays solid (islandBg): it is the "hardware".
    readonly property real glassAlpha: root.reduceTransparency ? 0.97 : 0.78
    readonly property color glass: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, root.glassAlpha)
    // Slightly denser glass for small floating things (notification cards, OSD).
    readonly property color glassThick: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, Math.min(0.97, root.glassAlpha + 0.08))
    readonly property color glassHighlight: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.dark ? 0.08 : 0.35)
    readonly property color glassEdge: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.dark ? 0.06 : 0.10)
    readonly property color shadowColor: Qt.rgba(0, 0, 0, root.dark ? 0.45 : 0.20)
    // Scrim behind modal surfaces – light, the blur already separates the layers.
    readonly property real scrimAlpha: root.reduceTransparency ? 0.5 : 0.35
    readonly property color scrimColor: Qt.rgba(root.scrim.r, root.scrim.g, root.scrim.b, root.scrimAlpha)

    // ── Typography ──────────────────────────────────────────
    // Inter for UI text (Ubuntu: fonts-inter); JetBrainsMono Nerd Font for Nerd Font glyph
    // icons (Inter has none – they would render as tofu), the island clock, numbers that
    // change in place (percentages, times) and keycaps. Both can be changed in the settings
    // panel (Settings.uiFont / Settings.monoFont; "" = default). The mono font must be a
    // Nerd Font, or the bar's icons turn into boxes.
    readonly property string defaultFont: "Inter"
    readonly property string defaultFontMono: "JetBrainsMono Nerd Font"
    readonly property string font: String(Settings.uiFont ?? "").trim() || root.defaultFont
    readonly property string fontMono: String(Settings.monoFont ?? "").trim() || root.defaultFontMono
    readonly property int fontSizeSmall: root.fontPx(11)   // captions, chips, hints
    readonly property int fontSize: root.fontPx(13)        // body
    readonly property int fontSizeLarge: root.fontPx(16)   // emphasised body, search fields
    readonly property int fontSizeTitle: root.fontPx(20)   // panel titles
    // Size-specific tracking: tighter for large text, a touch looser for small labels.
    function tracking(size: real): real {
        if (size >= root.fontPx(18)) return -0.02 * size;
        if (size <= root.fontPx(11)) return 0.02 * size;
        return 0;
    }

    // ── Motion ──────────────────────────────────────────────
    readonly property int animMs: 180
    // Fades (opacity) and the delay before a closed overlay frees its window (exit path).
    readonly property int fadeInMs: root.reduceMotion ? 140 : 200
    readonly property int fadeOutMs: root.reduceMotion ? 120 : 170
    readonly property int exitMs: root.fadeOutMs + 90
    // Press feedback for everything clickable.
    readonly property real pressScale: root.reduceMotion ? 1.0 : 0.96
    readonly property int pressMs: 100
    // Enter / exit of the overlays: they grow out of the island.
    readonly property real enterScale: root.reduceMotion ? 1.0 : 0.94
    readonly property int enterOffset: root.reduceMotion ? 0 : -root.px(14)

    // Springs (SpringAnimation). Qt integrates in fixed 16 ms steps:
    //     v += spring·(to − x) − damping·v;   x += v·0.016
    // which is a mass-spring with stiffness k = spring / 0.016 s⁻² and damping coefficient
    // c = −ln(1 − damping) / 0.016 s⁻¹ (mass 1). Apple-style parameters map as
    //     ω = 2π / response,  k = ω²,  ζ = c / 2ω.
    // response 0.35 s → ω ≈ 17.95 rad/s → k ≈ 322 → spring ≈ 5.2.
    //   panels: damping 0.50 – measured with Qt's integrator: no overshoot (behaves as
    //           ζ = 1, critically damped), ~0.22 s to 95 %;
    //   island: damping 0.40 – ~2 % overshoot, the same as a continuous ζ ≈ 0.8 spring:
    //           only the island (the physical object) bounces.
    // A Behavior { SpringAnimation } starts from the current value and velocity, so a
    // reversal mid-flight (re-opening while closing) is smooth.
    readonly property real springStiffness: 5.2
    readonly property real springDampingPanel: 0.5
    readonly property real springDampingIsland: 0.4
}
