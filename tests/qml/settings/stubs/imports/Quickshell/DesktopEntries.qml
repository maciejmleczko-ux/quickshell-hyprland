pragma Singleton
import QtQuick
QtObject {
    function heuristicLookup(id) { return id === "kitty" ? { id: "kitty", name: "kitty", icon: "kitty" } : null }
}
