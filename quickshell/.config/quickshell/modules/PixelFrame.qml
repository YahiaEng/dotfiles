import QtQuick
import QtQuick.Shapes

Shape {
    id: frame
    property color surface: Colours.surface
    property color light: Colours.primary
    property color shade: Colours.outline
    property real stepSize: 3
    property bool deepRim: false
    readonly property real u: Math.min(stepSize, width / 8, height / 8)
    function outline(n: real): string {
        const a = n, b = n + u, c = n + 2*u;
        const w = width-n, h = height-n;
        return "M "+c+" "+a+" H "+(w-2*u)+" V "+b+" H "+(w-u)+" V "+c+" H "+w+
            " V "+(h-2*u)+" H "+(w-u)+" V "+(h-u)+" H "+(w-2*u)+" V "+h+
            " H "+c+" V "+(h-u)+" H "+b+" V "+(h-2*u)+" H "+a+" V "+c+" H "+b+" V "+b+" H "+c+" Z";
    }
    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillColor: frame.shade
        PathSvg { path: frame.outline(0) + frame.outline(frame.u / 2) }
    }
    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillColor: frame.light
        PathSvg { path: frame.outline(frame.u / 2) + frame.outline(frame.u) }
    }
    ShapePath {
        strokeWidth: -1
        fillColor: frame.surface
        PathSvg { path: frame.outline(frame.u) }
    }

    Rectangle {
        visible: frame.deepRim && width > 0
        x: 2 * frame.u + 1
        y: frame.height - frame.u - height
        width: Math.max(0, frame.width - 2 * x)
        height: 2
        color: Qt.tint(frame.surface, Qt.alpha(Colours.shadeBlack, 0.32))
    }

    Rectangle {
        visible: frame.deepRim && width > 0
        x: 2 * frame.u + 1
        y: frame.u
        width: Math.max(0, frame.width - 2 * x)
        height: 1
        color: Qt.tint(frame.surface, Qt.alpha(frame.light, 0.35))
    }
}
