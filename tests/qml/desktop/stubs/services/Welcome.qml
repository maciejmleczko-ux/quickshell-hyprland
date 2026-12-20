pragma Singleton
import QtQuick
QtObject {
    property string firstName: "Ania"
    property string version: "0.4.0"
    property int marked: 0
    function markShown() { marked++ }
}
