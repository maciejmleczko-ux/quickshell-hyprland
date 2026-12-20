import QtQuick
import "../../common"

// Single-line text field. `text` is the stored value; `accepted(value)` fires on Enter and
// when the field loses focus (trimmed). Esc reverts the edit and hands focus to
// `escapeTarget` (the panel), so a second Esc closes the panel.
Rectangle {
    id: root

    property string text: ""
    property string placeholder: ""
    property Item escapeTarget: null
    property int icon: 0
    signal accepted(string value)

    implicitWidth: Theme.px(220)
    implicitHeight: Theme.px(30)
    radius: Theme.radiusSmall
    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.07 : 0.06)
    border.width: textInput.activeFocus ? 2 : 1
    border.color: textInput.activeFocus ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6) : Theme.glassEdge
    opacity: root.enabled ? 1 : 0.4

    onTextChanged: if (!textInput.activeFocus) textInput.text = root.text
    Component.onCompleted: textInput.text = root.text

    Glyph {
        id: glyph
        visible: root.icon > 0
        anchors.left: parent.left
        anchors.leftMargin: Theme.px(9)
        anchors.verticalCenter: parent.verticalCenter
        code: root.icon
        size: Theme.fontSize
        color: textInput.activeFocus ? Theme.accent : Theme.fgDim
    }

    TextInput {
        id: textInput
        anchors.fill: parent
        anchors.leftMargin: root.icon > 0 ? glyph.anchors.leftMargin + glyph.implicitWidth + Theme.px(6) : Theme.px(10)
        anchors.rightMargin: Theme.px(10)
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.fg
        selectionColor: Theme.accent
        selectedTextColor: Theme.bg
        selectByMouse: true
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        activeFocusOnTab: true

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            visible: textInput.text === "" && !textInput.activeFocus
            text: root.placeholder
            color: Theme.fgDim
            elide: Text.ElideRight
            font: textInput.font
        }

        onEditingFinished: {
            const v = textInput.text.trim();
            if (v !== root.text) root.accepted(v);
        }
        Keys.onEscapePressed: event => {
            textInput.text = root.text;
            if (root.escapeTarget) root.escapeTarget.forceActiveFocus();
            event.accepted = true;
        }
    }

    // Exposed so owners can focus / clear it (font search).
    property alias input: textInput
}
