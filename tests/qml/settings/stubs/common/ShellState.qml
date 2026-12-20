pragma Singleton
import QtQuick
QtObject {
    property string settingsSection: "windows"
    property bool settingsOpen: true
    property var overlayScreen: null
    function toggleDesktopEdit() {}
    function toggleAppearance(i) {}
    function showWelcome() {}
    function openSettings(s) { settingsSection = s }
}
