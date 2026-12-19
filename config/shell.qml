//@ pragma UseQApplication
// Hyprshell – entry point. Run with: qs -c hyprshell
import QtQuick
import Quickshell
import "modules/bar"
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

    // One bar per monitor
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Island {}
    WallpaperPicker {}
    Launcher {}
    NotificationPopups {}
    Osd {}
    PowerMenu {}
}
