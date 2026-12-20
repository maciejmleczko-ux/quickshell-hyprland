pragma Singleton
import QtQuick
QtObject { property string current: ""; function toUrl(p) { return p ? "file://" + p : "" } }
