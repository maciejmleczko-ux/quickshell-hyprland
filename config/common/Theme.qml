pragma Singleton
import QtQuick
import Quickshell

// Central colours, sizes and fonts. Edit this file to restyle the shell.
Singleton {
    // Palette (Catppuccin-like dark)
    readonly property color bg:        "#1e1e2e"
    readonly property color bgAlt:     "#181825"
    readonly property color surface:   "#313244"
    readonly property color surfaceHi: "#45475a"
    readonly property color fg:        "#cdd6f4"
    readonly property color fgDim:     "#a6adc8"
    readonly property color accent:    "#89b4fa"
    readonly property color accentAlt: "#cba6f7"
    readonly property color good:      "#a6e3a1"
    readonly property color warn:      "#f9e2af"
    readonly property color bad:       "#f38ba8"
    // Dynamic Island pill (pure black reads best on top of the bar)
    readonly property color islandBg:  "#000000"

    // Geometry
    readonly property int barHeight: 34
    readonly property int radius: 10
    readonly property int radiusSmall: 6
    readonly property int gap: 8
    readonly property int padding: 10
    // Widest the compact Dynamic Island gets; the bar keeps this much free in its centre.
    readonly property int islandCompactMaxWidth: 240

    // Typography
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeLarge: 16

    // Animation
    readonly property int animMs: 180
}
