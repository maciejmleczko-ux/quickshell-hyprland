pragma Singleton
import QtQuick
import "../modules/desktop/desktop.js" as Desk
QtObject {
    property var desktopWidgets: []
    readonly property var widgets: Desk.normalize(desktopWidgets)
    property bool showSeconds: true
    property bool desktopEditButton: true
    property bool dockEnabled: false
    property bool dockAutoHide: true
    property string barStyle: "island"
    property string barPosition: "top"
    property real uiScale: 1
}
