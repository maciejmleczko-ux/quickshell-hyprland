import QtQuick
import Quickshell
import Quickshell.Widgets

// Application / tray / notification icon with a fallback chain:
//   1. `icon` is an absolute path, file:/image:/http URL → used directly,
//   2. otherwise it is looked up in the icon theme (Quickshell.iconPath(icon, true);
//      the theme is chosen by `//@ pragma IconTheme` in shell.qml),
//   3. if that fails (empty name, unknown icon, broken file) → a rounded tile with the
//      first letter of `name`, in a theme colour picked by hashing the name.
Item {
    id: root

    // Icon name (e.g. "firefox"), absolute path or URL.
    property string icon: ""
    // Used for the fallback tile (letter + colour).
    property string name: ""
    property real size: 32

    implicitWidth: root.size
    implicitHeight: root.size

    readonly property string resolved: {
        let i = (root.icon || "").trim();
        if (i === "") return "";
        if (i.startsWith("/")) return "file://" + i;
        if (/^(file|image|qrc|https?):/.test(i)) return i;
        // Some .desktop files use "Icon=foo.png" without a path – theme lookups want "foo".
        i = i.replace(/\.(png|svg|svgz|xpm)$/i, "");
        return Quickshell.iconPath(i, true);
    }

    readonly property bool showTile: img.status === Image.Null || img.status === Image.Error

    IconImage {
        id: img
        anchors.fill: parent
        source: root.resolved
        asynchronous: true
        mipmap: true
        visible: !root.showTile
    }

    Rectangle {
        anchors.fill: parent
        visible: root.showTile
        radius: Math.round(root.size * 0.28)

        readonly property var palette: [Theme.accent, Theme.accentAlt, Theme.good, Theme.warn, Theme.bad]
        readonly property int hash: {
            const s = (root.name || root.icon || "?").toLowerCase();
            let h = 0;
            for (let k = 0; k < s.length; k++) h = (h * 31 + s.charCodeAt(k)) | 0;
            return Math.abs(h);
        }
        color: palette[hash % palette.length]

        Text {
            anchors.centerIn: parent
            text: {
                // First letter or digit (works for non-ASCII letters, e.g. "Łódź").
                for (const c of (root.name || root.icon || "")) {
                    if (c.toUpperCase() !== c.toLowerCase() || (c >= "0" && c <= "9")) return c.toUpperCase();
                }
                return "?";
            }
            color: Theme.bg
            font.family: Theme.font
            font.pixelSize: Math.max(8, Math.round(root.size * 0.5))
            font.bold: true
        }
    }
}
