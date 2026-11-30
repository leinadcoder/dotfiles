// A stroke icon drawn from SVG path data on a 24-unit grid (the mockup's
// icon set), scaled to `size`.
import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property string path
    property color color
    property real size: 18
    property real strokeWidth: 1.8

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.centerIn: parent
        width: 24
        height: 24
        scale: root.size / 24
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.path }
        }
    }
}
