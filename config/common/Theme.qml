pragma Singleton
import QtQuick
import Quickshell

// Central colours, sizes and fonts.
//
// The colours come from the active colour theme (services/ThemeService.qml, themes/*.json):
// ThemeService replaces `colors` and every colour below follows it with a short crossfade.
// To restyle permanently, add your own theme JSON (see README → "Motywy") instead of editing
// the colours here – the values in `colors` are only the startup default (Catppuccin Mocha).
Singleton {
    id: root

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

    // Geometry
    readonly property int barHeight: 34
    readonly property int radius: 10
    readonly property int radiusSmall: 6
    readonly property int gap: 8
    readonly property int padding: 10
    // Widest the compact Dynamic Island gets; the bar keeps this much free in its centre.

    // Typography
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeLarge: 16

    // Animation
    readonly property int animMs: 180
}
