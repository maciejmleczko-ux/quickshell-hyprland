import QtQuick
import QtQuick.Layouts
import "../../common"

// One row of a SettingsGroup: label (+ small secondary description) on the left, the
// control(s) on the right; optional full-width content below (`below`, e.g. a slider or an
// inline font list). A hairline separates it from the row above (not for the first one).
//   SettingsRow { label: "Sekundy"; description: "…"; Toggle { … } }
Item {
    id: root

    property string label: ""
    property string description: ""
    // Text colour of the description, e.g. Theme.warn for a hint.
    property color descriptionColor: Theme.fgDim
    default property alias control: slot.data
    property alias below: belowSlot.data
    // Hairline above the row: automatic (not on the first visible row of the group).
    readonly property bool divider: {
        const p = root.parent;
        if (!p) return false;
        const kids = p.children;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].visible) return kids[i] !== root;
        }
        return false;
    }

    readonly property real hPad: Theme.px(14)

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight

    Rectangle {
        visible: root.divider
        x: root.hPad
        width: root.width - root.hPad
        height: 1
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.10)
    }

    ColumnLayout {
        id: col
        x: root.hPad
        width: root.width - root.hPad * 2
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: Theme.px(46)
            spacing: Theme.px(12)

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.px(8)
                Layout.bottomMargin: Theme.px(8)
                spacing: Theme.px(2)

                Text {
                    Layout.fillWidth: true
                    text: root.label
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text {
                    visible: root.description !== ""
                    Layout.fillWidth: true
                    text: root.description
                    color: root.descriptionColor
                    wrapMode: Text.Wrap
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    lineHeight: 1.1
                }
            }

            Row {
                id: slot
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                spacing: Theme.px(10)
            }
        }

        ColumnLayout {
            id: belowSlot
            visible: belowSlot.children.length > 0
            Layout.fillWidth: true
            Layout.bottomMargin: Theme.px(12)
            spacing: Theme.px(8)
        }
    }
}
