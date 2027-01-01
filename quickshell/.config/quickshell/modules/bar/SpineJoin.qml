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
    property real joinRadius: radius
    property real startSpace: radius
    property real endSpace: radius
    property real skew: 0
    property bool flushStart: false
    property bool flushEnd: false
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: BarRoles.surfaceColour
        PathSvg {
            path: {
                const depth = join.vertical ? join.width : join.height;
                const span = join.vertical ? join.height : join.width;
                if (depth <= 0 || span <= 0) return "";
                const r = Math.min(join.radius, depth / 2, span / 2), k = 0.552285 * r;
                const f = Math.max(0, Math.min(r,join.joinRadius,join.startSpace));
                const l = Math.max(0, Math.min(r,join.joinRadius,join.endSpace));
                const q = 0.447715;
                function xy(x, y) {
                    const lean = join.skew * Math.max(0,Math.min(1,x/Math.max(1,depth*0.35)));
                    const offset = (x-depth/2)*lean;
                    x += (y-span/2)*lean;
                    y += offset;
                    return (join.vertical ? [join.onLeft ? x : depth - x, y] : [y, x]).join(" ") + " ";
                }
                const d = depth;
                const start = join.flushStart
                    ? "M" + xy(0,0) + "L" + xy(d+r,0) + "C" + xy(d+r-k,0) + xy(d,r-k) + xy(d,r)
                    : "M" + xy(0,-f) + "C" + xy(0,-q*f) + xy(q*f,0) + xy(f,0)
                        + "L" + xy(d-r,0) + "C" + xy(d-r+k,0) + xy(d,r-k) + xy(d,r);
                const end = join.flushEnd
                    ? "C" + xy(d,span-r+k) + xy(d+r-k,span) + xy(d+r,span) + "L" + xy(0,span)
                    : "C" + xy(d,span-r+k) + xy(d-r+k,span) + xy(d-r,span)
                        + "L" + xy(l,span) + "C" + xy(q*l,span) + xy(0,span+l*q) + xy(0,span+l);
                return start + "L" + xy(d,span-r) + end + "Z";
            }
        }
    }
}
