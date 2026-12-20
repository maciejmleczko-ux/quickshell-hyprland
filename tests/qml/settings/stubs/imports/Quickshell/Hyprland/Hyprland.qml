pragma Singleton
import QtQuick
QtObject {
    property bool usingLua: false
    property var toplevels: ({ values: [
        { address: "55aa01", lastIpcObject: { class: "kitty" } },
        { address: "55aa02", lastIpcObject: { class: "firefox" } },
        { address: "55aa03", lastIpcObject: { class: "org.gnome.Nautilus" } }
    ] })
    signal rawEvent(var event)
}
