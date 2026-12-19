import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../common"
import "../../services"

// Stacked notification popups in the top-right corner.
// The daemon itself lives in services/Notifs.qml.
Scope {
    id: root

    // Preferred card width; never wider than the screen minus 12 px on each side.
    readonly property int popupWidth: Theme.px(380)
    // Monitor the popups show on: the focused one when the first popup of a batch appears
    // (re-picked each time the stack empties and refills), so they never jump while visible.
    property var popupScreen: null
    readonly property bool hasPopups: Notifs.popups.length > 0
    onHasPopupsChanged: if (root.hasPopups) root.popupScreen = ShellState.focusedScreen()
    readonly property int defaultTimeoutMs: 5000

    PanelWindow {
        id: win
        screen: root.popupScreen
        visible: root.hasPopups
        color: "transparent"

        anchors {
            top: true
            right: true
        }
        margins {
            top: Theme.barHeight + Theme.gap
            right: Theme.gap
        }

        WlrLayershell.namespace: "hyprshell-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        readonly property int screenW: win.screen?.width ?? 1920
        implicitWidth: Math.max(160, Math.min(root.popupWidth, win.screenW - Theme.gap * 3))
        implicitHeight: Math.max(1, column.implicitHeight)

        Column {
            id: column
            width: parent.width
            spacing: Theme.gap

            Repeater {
                model: Notifs.popups.slice(0, 6)

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property var notif: modelData
                    readonly property bool critical: notif.urgency === NotificationUrgency.Critical

                    // DBus expire_timeout is in ms; -1 = server default, 0 = never.
                    readonly property int timeoutMs: {
                        if (critical) return 0;
                        const t = notif.expireTimeout;
                        if (t < 0) return root.defaultTimeoutMs;
                        if (t === 0) return 0;
                        return t < 100 ? t * 1000 : t; // tolerate seconds
                    }

                    width: column.width
                    implicitHeight: content.implicitHeight + Theme.padding * 2
                    radius: Theme.radius
                    color: Theme.bg
                    border.width: 1
                    border.color: critical ? Theme.bad : Theme.surfaceHi

                    Timer {
                        running: card.timeoutMs > 0 && !hoverWatch.hovered
                        interval: card.timeoutMs
                        onTriggered: Notifs.hidePopup(card.notif)
                    }

                    // Pause the expiry while the pointer is over the popup.
                    HoverHandler { id: hoverWatch }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        // Left click dismisses; right click only hides the popup.
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) Notifs.hidePopup(card.notif);
                            else card.notif.dismiss();
                        }
                    }

                    RowLayout {
                        id: content
                        anchors.fill: parent
                        anchors.margins: Theme.padding
                        spacing: Theme.padding

                        // Notification image (avatar, album art…) or the app icon with the
                        // AppIcon fallback chain (theme icon → path → letter tile).
                        Item {
                            // app icon → desktop-entry hint → .desktop file guessed from the app name
                            readonly property string appIconName: card.notif.appIcon
                                || (card.notif.desktopEntry ? (DesktopEntries.byId(card.notif.desktopEntry)?.icon ?? "") : "")
                                || (card.notif.appName ? (DesktopEntries.heuristicLookup(card.notif.appName)?.icon ?? "") : "")
                            visible: card.notif.image !== "" || appIconName !== ""
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: Theme.px(48)
                            Layout.preferredHeight: Theme.px(48)

                            Image {
                                anchors.fill: parent
                                visible: card.notif.image !== ""
                                source: card.notif.image
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 96
                                sourceSize.height: 96
                                asynchronous: true
                            }
                            AppIcon {
                                anchors.fill: parent
                                visible: card.notif.image === ""
                                size: Theme.px(48)
                                icon: parent.appIconName
                                name: card.notif.appName
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    text: card.notif.appName || "Notification"
                                    color: card.critical ? Theme.bad : Theme.accent
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: "󰅖"
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: card.notif.summary
                                visible: text !== ""
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: card.notif.body
                                visible: text !== ""
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                textFormat: Text.StyledText
                                wrapMode: Text.Wrap
                                maximumLineCount: 5
                                elide: Text.ElideRight
                                onLinkActivated: link => Qt.openUrlExternally(link)
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: card.notif.actions.length > 0
                                spacing: Theme.gap

                                Repeater {
                                    model: card.notif.actions

                                    delegate: Rectangle {
                                        id: actionBtn
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Theme.radiusSmall
                                        color: actionMouse.containsMouse ? Theme.surfaceHi : Theme.surface

                                        Text {
                                            anchors.centerIn: parent
                                            width: parent.width - Theme.padding
                                            horizontalAlignment: Text.AlignHCenter
                                            text: actionBtn.modelData.text
                                            color: Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSizeSmall
                                            elide: Text.ElideRight
                                        }

                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: actionBtn.modelData.invoke()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
