//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
// Hyprshell – entry point. Run with: qs -c hyprshell
//
// Icon theme for app icons (launcher, tray, notifications): the `IconTheme` pragma above
// (Quickshell reads `//@ pragma` lines only before the first import; the QS_ICON_THEME
// environment variable is the default, the pragma overrides it). Papirus-Dark comes from
// the papirus-icon-theme package (install.sh); change it to e.g. Papirus, Adwaita or
// breeze-dark (pragmas are read at process start only: restart qs, a reload is not enough).
// Missing icons fall back to hicolor and then to a letter tile (common/AppIcon.qml).
import QtQuick
import Quickshell
import "modules/cheatsheet"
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
    Cheatsheet {}
}
