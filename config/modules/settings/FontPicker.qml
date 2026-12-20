import QtQuick
import QtQuick.Layouts
import "../../common"

// Searchable list of the installed font families (Qt.fontFamilies()); each row is set in
// its own font, the current one carries a check mark. The first row is the default font.
//   FontPicker { current: Settings.uiFont; defaultFamily: "Inter"; onPicked: f => Settings.uiFont = f }
// `picked("")` = back to the default. `preferred` (substring, e.g. "Nerd Font") sorts the
// matching families first; `sample` is the text shown next to each name.
ColumnLayout {
    id: root

    property string current: ""
    property string defaultFamily: ""
    property string preferred: ""
    property string sample: "Zażółć gęślą jaźń 0123"
    property Item escapeTarget: null
    signal picked(string family)

    spacing: Theme.px(8)

    readonly property var families: {
        const all = Qt.fontFamilies().filter(f => f && !f.startsWith("."));
        // Unique (fontconfig can list a family twice) and sorted, `preferred` ones first.
        const uniq = Array.from(new Set(all));
        const pref = root.preferred.toLowerCase();
        uniq.sort((a, b) => {
            if (pref !== "") {
                const pa = a.toLowerCase().includes(pref), pb = b.toLowerCase().includes(pref);
                if (pa !== pb) return pa ? -1 : 1;
            }
            return a.localeCompare(b);
        });
        return uniq;
    }
    readonly property string query: field.input.text.trim().toLowerCase()
    readonly property var shown: {
        const list = root.query === "" ? root.families : root.families.filter(f => f.toLowerCase().includes(root.query));
        // Default first (as "" = follow the default).
        return (root.query === "" || root.defaultFamily.toLowerCase().includes(root.query)) ? [""].concat(list) : list;
    }

    function focusSearch(): void { field.input.forceActiveFocus() }

    SettingsField {
        id: field
        Layout.fillWidth: true
        icon: 0xF0349 // magnify
        placeholder: "Szukaj czcionki (" + Math.max(0, root.families.length) + " zainstalowanych)"
        escapeTarget: root.escapeTarget
        Keys.forwardTo: [list]
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.px(232)
        radius: Theme.radiusSmall + Theme.px(2)
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.45)
        border.width: 1
        border.color: Theme.glassEdge
        clip: true

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: Theme.px(4)
            model: root.shown
            boundsBehavior: Flickable.StopAtBounds
            spacing: 0
            currentIndex: -1
            keyNavigationEnabled: true

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property string family: row.modelData === "" ? root.defaultFamily : row.modelData
                readonly property bool isCurrent: row.modelData === ""
                    ? root.current === "" : root.current === row.modelData
                width: ListView.view.width
                height: Theme.px(36)
                radius: Theme.radiusSmall
                color: row.isCurrent ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                     : rowMouse.containsMouse || ListView.isCurrentItem ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
                     : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.px(10)
                    anchors.rightMargin: Theme.px(10)
                    spacing: Theme.px(10)

                    Text {
                        Layout.preferredWidth: Math.min(implicitWidth, row.width * 0.5)
                        text: row.modelData === "" ? "Domyślna – " + root.defaultFamily : row.modelData
                        color: row.isCurrent ? Theme.accent : Theme.fg
                        elide: Text.ElideRight
                        font.family: row.family
                        font.pixelSize: Theme.fontSize
                        font.weight: row.isCurrent ? Font.DemiBold : Font.Normal
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.sample
                        color: Theme.fgDim
                        elide: Text.ElideRight
                        font.family: row.family
                        font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                    }
                    Glyph {
                        visible: row.isCurrent
                        code: 0xF012C // check
                        size: Theme.fontSize
                        color: Theme.accent
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(row.modelData)
                }
            }

            Keys.onReturnPressed: if (list.currentIndex >= 0) root.picked(root.shown[list.currentIndex])
        }

        Text {
            anchors.centerIn: parent
            visible: list.count === 0
            text: "Brak czcionek dla „" + field.input.text.trim() + "”"
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
}
