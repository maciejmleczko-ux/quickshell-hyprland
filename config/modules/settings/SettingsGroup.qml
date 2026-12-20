import QtQuick
import QtQuick.Layouts
import "../../common"

// Inset grouped list (Apple style): an optional small title above, a rounded card holding
// SettingsRow items separated by hairlines, an optional footnote below.
//   SettingsGroup { title: "Skalowanie"; SettingsRow { … } SettingsRow { … } }
ColumnLayout {
    id: root

    property string title: ""
    property string footer: ""
    default property alias rows: body.data

    Layout.fillWidth: true
    spacing: Theme.px(6)

    Text {
        visible: root.title !== ""
        Layout.leftMargin: Theme.px(14)
        text: root.title.toUpperCase()
        color: Theme.fgDim
        font.family: Theme.font
        font.pixelSize: Theme.fontPx(10)
        font.weight: Font.DemiBold
        font.letterSpacing: Theme.px(0.8)
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight
        // Concentric with the content area of the panel.
        radius: Theme.radius
        color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, Theme.dark ? 0.55 : 0.6)
        border.width: 1
        border.color: Theme.glassEdge

        ColumnLayout {
            id: body
            width: parent.width
            spacing: 0
        }
    }

    Text {
        visible: root.footer !== ""
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(14)
        Layout.rightMargin: Theme.px(14)
        text: root.footer
        wrapMode: Text.Wrap
        color: Theme.fgDim
        opacity: 0.85
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        lineHeight: 1.15
    }
}
