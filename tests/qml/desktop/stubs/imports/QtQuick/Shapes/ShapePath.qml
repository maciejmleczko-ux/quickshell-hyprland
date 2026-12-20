import QtQuick
QtObject {
    enum CapStyle { FlatCap, SquareCap, RoundCap }
    enum JoinStyle { MiterJoin, BevelJoin, RoundJoin }
    default property list<QtObject> pathElements
    property color fillColor
    property color strokeColor
    property real strokeWidth
    property int capStyle
    property int joinStyle
    property QtObject fillGradient
}
