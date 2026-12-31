import QtQuick
import QtQuick.Shapes
import "../"

// Inward fillets stay on the rail as the visible portion of a drawer grows.
// Mirror the path only. Text and the input region stay in screen coordinates.
Shape {
    id: join
    property bool vertical: false
    property bool onLeft: false
    property real radius: 25
    property bool flushStart: false
    property bool flushEnd: false
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: Colours.surface
        PathSvg {
            path: {
                const depth = join.vertical ? join.width : join.height;
                const span = join.vertical ? join.height : join.width;
                if (depth <= 0 || span <= 0) return "";
                const r = Math.min(join.radius, depth / 2, span / 2), k = 0.552285 * r;
                function xy(x, y) {
                    return (join.vertical ? [join.onLeft ? x : depth - x, y] : [y, x]).join(" ") + " ";
                }
                const d = depth;
                const start = join.flushStart
                    ? "M" + xy(0,0) + "L" + xy(d+r,0) + "C" + xy(d+r-k,0) + xy(d,r-k) + xy(d,r)
                    : "M" + xy(0,-r) + "C" + xy(0,k-r) + xy(r-k,0) + xy(r,0)
                        + "L" + xy(d-r,0) + "C" + xy(d-r+k,0) + xy(d,r-k) + xy(d,r);
                const end = join.flushEnd
                    ? "C" + xy(d,span-r+k) + xy(d+r-k,span) + xy(d+r,span) + "L" + xy(0,span)
                    : "C" + xy(d,span-r+k) + xy(d-r+k,span) + xy(d-r,span)
                        + "L" + xy(r,span) + "C" + xy(r-k,span) + xy(0,span+r-k) + xy(0,span+r);
                return start + "L" + xy(d,span-r) + end + "Z";
            }
        }
    }
}
