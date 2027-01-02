import QtQuick
import QtQuick.Shapes
import "../"

// Inward fillets stay on the rail as the visible portion of a drawer grows.
// Mirror the path only. Text and the input region stay in screen coordinates.
Shape {
    id: join
    // Attached pages continue the bar across the seam, then drift toward
    // the opposite accent as the surface extends into the desktop.
    property real railSpan: 0
    property real railOffset: 0
    readonly property real span: vertical ? height : width
    readonly property real depth: vertical ? width : height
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
    readonly property LinearGradient sweep: LinearGradient {
        // The gradient coordinate is offset/span + along/span + slope*inward.
        // Project it onto the vector expected by Qt Quick Shapes.
        readonly property real along: 1 / Math.max(1, join.railSpan || join.span)
        spread: ShapeGradient.ReflectSpread
        readonly property real inward: join.railSpan > 0
            ? -0.80 / Math.max(1, join.depth) : 0
        readonly property real norm: along * along + inward * inward
        x1: join.vertical ? (join.onLeft ? 0 : join.width) : -join.railOffset
        y1: join.vertical ? -join.railOffset : 0
        x2: x1 + (join.vertical ? (join.onLeft ? inward : -inward) : along) / norm
        y2: y1 + (join.vertical ? along : inward) / norm
        GradientStop { position: 0; color: BarRoles.wash[0] }
        GradientStop { position: 0.25; color: BarRoles.wash[1] }
        GradientStop { position: 0.5; color: BarRoles.wash[2] }
        GradientStop { position: 0.75; color: BarRoles.wash[3] }
        GradientStop { position: 1; color: BarRoles.wash[4] }
    }
    ShapePath {
        fillGradient: join.sweep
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
