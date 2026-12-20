pragma Singleton
import QtQuick
QtObject {
    property bool desktopEditOpen: false
    property bool welcomeOpen: false
    property var overlayScreen: null
    property bool welcomeGreeting: false
    property int editToggles: 0
    function toggleDesktopEdit() { editToggles++ }
}
