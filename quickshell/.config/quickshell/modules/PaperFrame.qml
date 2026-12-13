import QtQuick
import QtQuick.Shapes

Item {
    id: sheet
    property color face: Colours.surface
    property color edge: Colours.outline
    property real stroke: 1
    property bool folded: false
    property real foldSize: 24
    property bool ticket: false
    property bool paperclip: false
    property real textureOpacity: AppearanceStyle.ink ? 0.30 : 0.82
    readonly property real depth: folded || ticket ? Math.min(folded ? corner / 4 : 2, 5, width / 12, height / 12) : 0
    readonly property real corner: folded || ticket ? Math.min(folded ? foldSize : 5, width / 5, height / 3) : 0
    readonly property real inset: stroke / 2
    readonly property real faceRight: Math.max(inset, width - depth - inset)
    readonly property real foldClearance: folded ? Math.ceil(width - faceRight + corner) : 0
    readonly property real foot: Math.max(inset, height - depth - inset)
    readonly property color cutEdge: Qt.alpha(edge, 0.82)
    readonly property url texture: visible ? Qt.resolvedUrl("../assets/paper/parchment.webp") : ""

    function outline(offset) {
        return [
            Qt.point(inset + offset, inset + offset),
            Qt.point(faceRight - corner + offset, inset + offset),
            Qt.point(faceRight + offset, inset + corner + offset),
            Qt.point(faceRight + offset, foot - depth + offset),
            Qt.point(faceRight - depth + offset, foot + offset),
            Qt.point(inset + offset, foot + offset),
            Qt.point(inset + offset, inset + offset)
        ];
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: sheet.depth > 0 && sheet.stroke > 0 ? sheet.stroke : -1
            PathPolyline { path: sheet.outline(sheet.depth) }
            fillColor: sheet.depth > 0 ? Qt.darker(sheet.face, AppearanceStyle.ink ? 1.45 : 1.24) : "transparent"
            strokeColor: sheet.depth > 0 ? sheet.cutEdge : "transparent"
        }
        ShapePath {
            strokeWidth: sheet.stroke > 0 ? sheet.stroke : -1
            strokeColor: sheet.cutEdge
            PathPolyline { path: sheet.outline(0) }
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: sheet.foot
                GradientStop { position: 0; color: Qt.lighter(sheet.face, AppearanceStyle.ink ? 1.15 : 1.045) }
                GradientStop { position: 0.23; color: sheet.face }
                GradientStop { position: 0.84; color: sheet.face }
                GradientStop { position: 1; color: Qt.darker(sheet.face, 1.07) }
            }
        }
    }

    // The same tile origin runs through both strips of the cut sheet.
    Image {
        source: sheet.texture
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        opacity: sheet.textureOpacity
        x: Math.ceil(sheet.inset)
        y: Math.ceil(sheet.inset)
        width: Math.max(0, sheet.faceRight - sheet.corner - x)
        height: Math.ceil(sheet.corner)
        visible: sheet.corner > 0
    }
    Item {
        x: Math.ceil(sheet.inset)
        y: Math.ceil(sheet.inset + sheet.corner)
        width: Math.max(0, sheet.faceRight - sheet.depth - x)
        height: Math.max(0, sheet.foot - y - sheet.inset)
        clip: sheet.corner > 0
        Image {
            source: sheet.texture
            fillMode: Image.Tile
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignTop
            opacity: sheet.textureOpacity
            y: Math.ceil(sheet.inset) - parent.y
            width: parent.width
            height: parent.height - y
        }
    }

    Shape {
        x: sheet.faceRight - sheet.corner
        y: sheet.inset
        width: sheet.corner
        height: width
        visible: sheet.folded
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1
            strokeColor: Qt.alpha(sheet.edge, 0.62)
            fillColor: Qt.darker(sheet.face, AppearanceStyle.ink ? 1.25 : 1.14)
            PathPolyline {
                path: [Qt.point(0, 0), Qt.point(sheet.corner, sheet.corner), Qt.point(0, sheet.corner), Qt.point(0, 0)]
            }
        }
    }

    Shape {
        x: 12
        y: 1
        width: 14
        height: 25
        visible: sheet.paperclip
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Colours.primary
            strokeWidth: 1.7
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            startX: 11; startY: 5
            PathLine { x: 11; y: 18 }
            PathQuad { x: 3; y: 18; controlX: 7; controlY: 25 }
            PathLine { x: 3; y: 4 }
            PathQuad { x: 8; y: 4; controlX: 5.5; controlY: 0 }
            PathLine { x: 8; y: 15 }
        }
    }
}
