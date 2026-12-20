import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../services"

// "Notatki": quick notes (services/Notes.qml). Enter adds, click the circle to tick off,
// double-click (or the pencil) edits in place, the bin deletes.
Item {
    id: root

    signal escapePressed()
    function focusInput(): void { input.forceActiveFocus() }
    function startTyping(t: string): void {
        input.forceActiveFocus();
        if (t.length === 1 && t >= " ") input.insert(input.cursorPosition, t);
    }

    property string editingId: ""

    function relTime(ms: real): string {
        const d = (Date.now() - ms) / 1000;
        if (d < 60) return "przed chwilą";
        if (d < 3600) return Math.floor(d / 60) + " min temu";
        if (d < 86400) return Math.floor(d / 3600) + " godz. temu";
        const days = Math.floor(d / 86400);
        if (days === 1) return "wczoraj";
        if (days < 7) return days + " dni temu";
        return Qt.formatDate(new Date(ms), "d.MM.yyyy");
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.px(12)

        // ── New note ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.px(44)
            radius: Theme.radiusSmall + Theme.px(4)
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.6)
            border.width: 1
            border.color: input.activeFocus ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.6) : "transparent"
            Behavior on border.color { ColorAnimation { duration: Theme.animMs } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.px(12)
                anchors.rightMargin: Theme.px(6)
                spacing: Theme.px(8)

                Glyph {
                    code: 0xF0415 // plus
                    size: Theme.fontSizeLarge
                    color: input.text !== "" ? Theme.accent : Theme.fgDim
                }
                TextInput {
                    id: input
                    Layout.fillWidth: true
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.bg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                    clip: true
                    onAccepted: {
                        Notes.add(text);
                        text = "";
                    }
                    Keys.onEscapePressed: event => {
                        if (text !== "") text = "";
                        else root.escapePressed();
                        event.accepted = true;
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: "Nowa notatka…"
                        color: Theme.fgDim
                        font: input.font
                    }
                }
                ActionButton {
                    visible: input.text !== ""
                    code: 0xF012C // check
                    size: Theme.px(32)
                    variant: "primary"
                    onClicked: { Notes.add(input.text); input.text = ""; }
                }
            }
        }

        // ── List ──
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.px(4)
            boundsBehavior: Flickable.StopAtBounds
            model: Notes.notes

            add: Transition {
                enabled: !Theme.reduceMotion
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.fadeInMs }
            }
            displaced: Transition {
                enabled: !Theme.reduceMotion
                NumberAnimation { property: "y"; duration: Theme.animMs; easing.type: Easing.OutCubic }
            }

            delegate: Rectangle {
                id: note
                required property var modelData
                readonly property bool editing: root.editingId === note.modelData.id
                width: list.width
                implicitHeight: noteRow.implicitHeight + Theme.px(18)
                radius: Theme.radiusSmall + Theme.px(2)
                color: hover.hovered || note.editing ? Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)
                    : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.3)
                Behavior on color { ColorAnimation { duration: Theme.animMs } }

                HoverHandler { id: hover }

                RowLayout {
                    id: noteRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.px(10)
                    anchors.rightMargin: Theme.px(6)
                    spacing: Theme.px(10)

                    // Done toggle
                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: Theme.px(1)
                        implicitWidth: Theme.px(20); implicitHeight: implicitWidth
                        radius: width / 2
                        color: note.modelData.done ? Theme.accent : "transparent"
                        border.width: Theme.px(2) > 1 ? Theme.px(2) : 2
                        border.color: note.modelData.done ? Theme.accent : Theme.fgDim
                        Glyph {
                            anchors.centerIn: parent
                            visible: note.modelData.done
                            code: 0xF012C
                            size: Theme.px(13)
                            color: Theme.bg
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -Theme.px(6)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notes.toggle(note.modelData.id)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(2)

                        Text {
                            Layout.fillWidth: true
                            visible: !note.editing
                            text: note.modelData.text
                            wrapMode: Text.Wrap
                            maximumLineCount: 6
                            elide: Text.ElideRight
                            color: note.modelData.done ? Theme.fgDim : Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                            font.strikeout: note.modelData.done
                            MouseArea {
                                anchors.fill: parent
                                onDoubleClicked: root.editingId = note.modelData.id
                            }
                        }
                        TextInput {
                            id: editor
                            Layout.fillWidth: true
                            visible: note.editing
                            text: note.modelData.text
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.bg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                            wrapMode: TextInput.Wrap
                            onVisibleChanged: if (visible) { forceActiveFocus(); selectAll(); }
                            onAccepted: { Notes.edit(note.modelData.id, text); root.editingId = ""; input.forceActiveFocus(); }
                            Keys.onEscapePressed: event => { root.editingId = ""; input.forceActiveFocus(); event.accepted = true; }
                        }
                        Text {
                            text: root.relTime(note.modelData.created || 0)
                            color: Theme.fgDim
                            opacity: 0.8
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(1)
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignTop
                        spacing: Theme.px(2)
                        opacity: hover.hovered || note.editing ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                        ActionButton {
                            code: note.editing ? 0xF012C : 0xF03EB // check / pencil
                            size: Theme.px(28)
                            variant: "ghost"
                            onClicked: {
                                if (note.editing) { Notes.edit(note.modelData.id, editor.text); root.editingId = ""; }
                                else root.editingId = note.modelData.id;
                            }
                        }
                        ActionButton {
                            code: 0xF09E7 // delete-outline
                            size: Theme.px(28)
                            variant: "ghost"
                            onClicked: Notes.remove(note.modelData.id)
                        }
                    }
                }
            }

            // Empty state
            Column {
                anchors.centerIn: parent
                visible: list.count === 0
                spacing: Theme.px(6)
                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    code: 0xF11D7 // note-text-outline
                    size: Theme.px(36)
                    color: Theme.fgDim
                    opacity: 0.6
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Brak notatek"
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                }
            }
        }

        // ── Footer ──
        RowLayout {
            Layout.fillWidth: true
            visible: Notes.count > 0
            Text {
                Layout.fillWidth: true
                text: Notes.openCount + " do zrobienia · " + (Notes.count - Notes.openCount) + " ukończone"
                color: Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
            }
            Text {
                visible: Notes.count > Notes.openCount
                text: "Wyczyść ukończone"
                color: clearMouse.containsMouse ? Theme.accent : Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notes.clearDone()
                }
            }
        }
    }
}
