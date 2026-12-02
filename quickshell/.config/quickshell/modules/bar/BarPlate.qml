import QtQuick
import QtQuick.Shapes
import "../"
import "barshape.js" as BarShape

Shape {
    id: root
    property string part: "start"
    property var corners: BarShape.corners(BarStyle.shape, part)
    property bool vertical: false
    property bool openEdge: false
    property color fill: BarRoles.shapeSurface
    property color rim: BarRoles.shapeRim
    property real lineWidth: 1

    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: root.fill
        PathSvg { path: BarShape.outline(root.width, root.height, root.vertical, root.corners, 0, false) }
    }
    ShapePath {
        strokeWidth: root.rim.a > 0 ? root.lineWidth : -1
        strokeColor: root.rim
        fillColor: "transparent"
        PathSvg {
            path: BarShape.outline(root.width, root.height, root.vertical, root.corners,
                root.lineWidth / 2, root.openEdge)
        }
    }
}
