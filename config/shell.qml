//@ pragma UseQApplication
// Hyprshell – entry point. Run with: qs -c hyprshell
import QtQuick
import Quickshell
import "modules/launcher"
import "modules/notifications"
import "modules/osd"
import "modules/power"
import "modules/island"
import "modules/wallpaper"

ShellRoot {
    // Wallpaper drawn by the shell itself (background layer), one per monitor
    Variants {
        model: Quickshell.screens
        Background {
            required property var modelData
            screen: modelData
        }
    }

    // Top bar = Dynamic Island (one floating pill per monitor, see modules/island)
    Island {}

    WallpaperPicker {}
    Launcher {}
    NotificationPopups {}
    Osd {}
    PowerMenu {}
}
