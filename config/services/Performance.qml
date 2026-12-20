pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "perf.js" as Perf

// Performance mode (Settings.performanceMode: "auto" | "balanced" | "low", see perf.js).
// "auto" switches to the low profile while the computer runs on battery (UPower).
//
// Consumers read the knobs here or through Theme:
//   Theme.reduceMotion / reduceTransparency  (also forced by the HYPRSHELL_REDUCE_* env flags)
//   Theme.shadows                            GlassPanel knock-out shadows
//   Theme.thumbHeight                        wallpaper carousel thumbnail decode height
//   Cava (cavaFps), SystemStats (statsMs), HyprSettings (Hyprland effects, opt-in)
Singleton {
    id: root

    readonly property string mode: Perf.normalizeMode(Settings.performanceMode)
    readonly property bool onBattery: UPower.onBattery ?? false
    readonly property string level: Perf.resolve(root.mode, root.onBattery)
    readonly property bool low: root.level === "low"
    readonly property var profile: Perf.profile(root.level)

    readonly property bool reduceMotion: root.profile.reduceMotion
    readonly property bool reduceTransparency: root.profile.reduceTransparency
    readonly property bool shadows: root.profile.shadows
    readonly property int cavaFps: root.profile.cavaFps
    readonly property int statsMs: root.profile.statsMs
    readonly property int thumbHeight: root.profile.thumbHeight
}
