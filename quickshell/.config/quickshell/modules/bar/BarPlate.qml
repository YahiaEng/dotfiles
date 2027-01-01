import QtQuick
import QtQuick.Shapes
import "../"
import "barshape.js" as BarShape

Shape {
    id: root
    property string part: "start"
    property bool railMenu: false
    property var corners: {
        if (!railMenu) return BarShape.corners(BarStyle.shape, part);
        const r = BarStyle.shape === "mosaic" ? 18 : BarStyle.shape === "cove" ? 26 : BarStyle.shape === "console" ? 9 : 0;
        return [r, r, r, r];
    }
    property bool vertical: false
    property bool openEdge: false
    property color fill: BarRoles.shapeSurface
    property color rim: BarRoles.shapeRim
    property real lineWidth: 1
    property string hudPart: ""

    PixelFrame {
        anchors.fill: parent
        visible: AppearanceStyle.pixel
        surface: root.hudPart ? BarRoles.surfaceColour : Qt.rgba(root.fill.r, root.fill.g, root.fill.b, 1)
        light: root.hudPart === "start" ? BarRoles.secondaryAccent
            : root.hudPart === "end" ? BarRoles.alternateAccent : root.rim === BarRoles.shapeRim ? BarRoles.accent : root.rim
        shade: Qt.tint(BarRoles.surfaceColour, Qt.alpha(BarRoles.shadow, 0.35))
        deepRim: true
        stepSize: root.hudPart ? 3 : Math.min(3, Math.max(1, root.lineWidth + 1))
    }
    Rectangle {
        visible: root.hudPart === "center"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: Math.min(52, parent.width / 4)
        height: 3
        color: BarRoles.accent
        anchors.bottomMargin: 2
    }
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: AppearanceStyle.pixel ? "transparent" : root.fill
        PathSvg { path: BarShape.outline(root.width, root.height, root.vertical, root.corners, 0, false) }
    }
    ShapePath {
        strokeWidth: !AppearanceStyle.pixel && root.rim.a > 0 ? root.lineWidth : -1
        strokeColor: root.rim
        fillColor: "transparent"
        PathSvg {
            path: BarShape.outline(root.width, root.height, root.vertical, root.corners,
                root.lineWidth / 2, root.openEdge)
        }
    }
}
