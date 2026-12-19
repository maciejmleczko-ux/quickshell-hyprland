//@ pragma UseQApplication
// Hyprshell – entry point. Run with: qs -c hyprshell
import QtQuick
import Quickshell
import "modules/bar"
import "modules/launcher"
import "modules/notifications"
import "modules/osd"
import "modules/power"

ShellRoot {
    // One bar per monitor
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Launcher {}
    NotificationPopups {}
    Osd {}
    PowerMenu {}
}
