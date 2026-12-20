pragma Singleton
import QtQuick
// Settings stub: the keys used by the Okna / Terminal pages and services.
QtObject {
    property bool ready: true
    property string dir: "/home/jan/.config/hyprshell"
    property int windowRounding: 10
    property bool windowRoundingManaged: false
    property bool shellRoundingFollow: false
    property bool windowOpacityManaged: false
    property real windowActiveOpacity: 1.0
    property real windowInactiveOpacity: 1.0
    property real windowFullscreenOpacity: 1.0
    property bool windowDimManaged: false
    property bool windowDimInactive: false
    property real windowDimStrength: 0.3
    property var windowAppOpacity: []
    property bool terminalManaged: false
    property string terminalTheme: ""
    property string terminalFont: ""
    property real terminalFontSize: 11
    property real terminalOpacity: 1.0
    property int terminalPadding: 8
    property string terminalCursor: "beam"
    property bool terminalCursorBlink: true
    property string terminalTabBar: "powerline"
    property bool promptManaged: false
    property string promptPreset: "minimal"
    property string promptEngine: "auto"
    property bool promptUserHost: false
    property bool promptGit: true
    property bool promptStatus: true
    property bool promptTime: false
    property string promptPath: "short"
    property string monoFont: ""
    property string performanceMode: "auto"
    property bool hyprEcoManaged: false
    function reset(keys) {}
}
