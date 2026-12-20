pragma Singleton
import QtQuick
QtObject {
    property bool hasPlayer: true
    property bool playing: true
    property string title: "Midnight City"
    property string artist: "M83"
    property string identity: "Spotify"
    property string artUrl: ""
    property real progress: 0.42
    function previous() {}
    function next() {}
    function togglePlaying() {}
}
