//@ pragma UseQApplication
//@ pragma IconTheme Adwaita
// Hyprshell – entry point. Run with: qs -c hyprshell
//
// Icon theme for app icons (launcher, tray, notifications): the `IconTheme` pragma above
// (Quickshell reads `//@ pragma` lines only before the first import; the QS_ICON_THEME
// environment variable is the default, the pragma overrides it). Adwaita only ships GNOME's
// own and generic icons and inherits hicolor, so every other app shows its ORIGINAL icon
// (the one it installs into /usr/share/icons/hicolor). Set e.g. Papirus-Dark for a uniform
// stylised look (pragmas are read at process start only: restart qs, a reload is not enough).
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
import "modules/sidebar"
import "modules/desktop"
import "modules/media"
import "modules/dock"
import "modules/settings"

ShellRoot {
    // Wallpaper drawn by the shell itself (background layer), one per monitor
    Variants {
        model: Quickshell.screens
        Background {
            required property var modelData
            screen: modelData
        }
    }

    // Desktop widgets (analog clock, GitHub contributions) on the background layer, per monitor
    Variants {
        model: Quickshell.screens
        DesktopWidgets {
            required property var modelData
            screen: modelData
        }
    }

    // Bar (flat full-width or floating island, see Settings.barStyle); its centre morphs like
    // a Dynamic Island. One per monitor, see modules/island.
    Island {}

    // Dock with pinned + running apps, per monitor
    Variants {
        model: Quickshell.screens
        Dock {
            required property var modelData
            screen: modelData
        }
    }

    Sidebar {}
    MediaPanel {}

    WallpaperPicker {}
    Launcher {}
    NotificationPopups {}
    Osd {}
    PowerMenu {}
    Cheatsheet {}
    SettingsPanel {}
}
