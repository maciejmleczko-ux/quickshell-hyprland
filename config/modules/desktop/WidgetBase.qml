import QtQuick
import "../../common"

// Base of every desktop widget (widgets/*.qml), set by WidgetFrame / the gallery:
//   sc          size factor (Theme.uiScale × screen factor × the widget's own scale);
//               draw with u(px) so the widget stays crisp at any scale
//   options     the widget's options (desktop.js TYPES[].options merged with the user's)
//   live        false while the desktop is covered by windows: stop timers / sampling
//   preview     true in the gallery (no interaction, no side effects)
//   editing     true in the desktop editor (show placeholders instead of hiding)
//   accentColor resolved options.accent
// `hidden` = nothing to show (e.g. no temperature sensor): the frame hides the widget
// outside the editor.
Item {
    id: base

    property real sc: 1
    property var options: ({})
    property bool live: true
    property bool preview: false
    property bool editing: false
    property color accentColor: Theme.accent
    property bool hidden: false
    // Width of the screen area the widget lives in (wide widgets cap themselves to it).
    property real areaWidth: 1920
    // True while a text field inside wants the keyboard (the desktop layer then takes focus).
    property bool wantsKeyboard: false

    function u(v: real): real { return v * base.sc }
    function opt(key: string, def: var): var {
        const v = base.options ? base.options[key] : undefined;
        return v === undefined ? def : v;
    }
}
