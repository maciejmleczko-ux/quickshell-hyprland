pragma Singleton
import QtQuick
// Theme stub (Catppuccin Mocha) for the settings pages; `colors` like the real Theme.
QtObject {
    readonly property string shellName: "hyprshell"
    property var colors: ({ dark: true, bg: "#1e1e2e", bgAlt: "#181825", surface: "#313244", surfaceHi: "#45475a",
        fg: "#cdd6f4", fgDim: "#a6adc8", accent: "#89b4fa", accentAlt: "#cba6f7", good: "#a6e3a1", warn: "#f9e2af", bad: "#f38ba8" })
    readonly property bool dark: colors.dark !== false
    readonly property color bg: colors.bg
    readonly property color bgAlt: colors.bgAlt
    readonly property color surface: colors.surface
    readonly property color surfaceHi: colors.surfaceHi
    readonly property color fg: colors.fg
    readonly property color fgDim: colors.fgDim
    readonly property color accent: colors.accent
    readonly property color accentAlt: colors.accentAlt
    readonly property color good: colors.good
    readonly property color warn: colors.warn
    readonly property color bad: colors.bad
    property color scrim: "#000000"
    property real uiScale: 1
    property bool uiScaleFromEnv: false
    property real fontScale: 1
    function px(v) { return Math.round(v) }
    function fontPx(v) { return Math.round(v) }
    function concentric(o, i) { return Math.max(4, Math.round(o - i)) }
    function tracking(s) { return 0 }
    property bool reduceMotion: false
    property bool reduceTransparency: false
    property bool envReduceMotion: false
    property bool shadows: true
    property int thumbHeight: 512
    property bool barAtBottom: false
    property int islandBottom: 40
    property int gap: 8
    property int radius: 14
    property int radiusLarge: 22
    property int radiusSmall: 8
    property int animMs: 180
    property int pressMs: 100
    property real pressScale: 0.96
    property int fadeInMs: 200
    property int fadeOutMs: 170
    property int exitMs: 260
    property real enterScale: 0.94
    property int enterOffset: -14
    property real springStiffness: 5.2
    property real springDampingPanel: 0.5
    property string font: "sans-serif"
    property string fontMono: "monospace"
    property int fontSizeSmall: 11
    property int fontSize: 13
    property int fontSizeLarge: 16
    property int fontSizeTitle: 20
    property color glass: Qt.rgba(0.12, 0.12, 0.18, 0.78)
    property color glassThick: Qt.rgba(0.12, 0.12, 0.18, 0.86)
    property color glassHighlight: Qt.rgba(1, 1, 1, 0.08)
    property color glassEdge: Qt.rgba(1, 1, 1, 0.06)
    property color shadowColor: Qt.rgba(0, 0, 0, 0.45)
    property color scrimColor: Qt.rgba(0, 0, 0, 0.35)
}
