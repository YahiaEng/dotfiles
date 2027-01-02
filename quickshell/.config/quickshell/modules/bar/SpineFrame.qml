import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"

// Thin layer surfaces keep the centre of each output free of shell buffers.
// Reservations never depend on the open drawer or its animation.
Scope {
    id: frame
    required property var host
    readonly property bool mounted: host.spine && host.visible && host.zoneReserved
    readonly property int rim: host.frameInset
    readonly property int radius: host.dimensions.radius
    readonly property string edge: host.vertical ? (host.onLeft ? "left" : "right") : "top"

    readonly property var leadingStrip: strips.instances.find(strip =>
        strip.modelData === (host.vertical ? "top" : "left"))
    readonly property int leadingSpan: host.vertical ? leadingStrip?.width ?? 0 : leadingStrip?.height ?? 0

    Variants {
        id: strips
        model: frame.mounted ? ["left", "right", "top", "bottom"].filter(side => side !== frame.edge) : []
        PanelWindow {
            id: strip
            required property string modelData
            readonly property bool side: modelData === "left" || modelData === "right"
            screen: frame.host.screen
            anchors {
                top: strip.modelData !== "bottom"
                bottom: strip.modelData !== "top"
                left: strip.modelData !== "right"
                right: strip.modelData !== "left"
            }
            implicitWidth: side ? frame.rim : 0
            implicitHeight: side ? 0 : frame.rim
            exclusiveZone: frame.rim
            WlrLayershell.namespace: "atlas-spine-" + modelData
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                visible: frame.host.barRendered
                gradient: GlowGradient {
                    vertical: frame.host.vertical
                    endpoint: strip.side === frame.host.vertical ? -1
                        : strip.modelData === "top" || strip.modelData === "left" ? 0 : 4
                }
            }
            Item {
                anchors.centerIn: parent
                height: parent.height
                width: Math.min(320, parent.width)
                HoverHandler {
                    enabled: frame.host.barRendered && !strip.side
                    onHoveredChanged: if (hovered) dwell.restart(); else dwell.stop()
                }
                Timer {
                    id: dwell
                    interval: Design.edgeBarDwellMs
                    onTriggered: {
                        if (strip.modelData === "bottom") frame.host.launcherDwellTriggered();
                        else frame.host.dashboardDwellTriggered();
                    }
                }
            }
        }
    }

    // Draw only the two pairs of inner corners, independent of the order
    // in which the compositor arranged the four exclusive layers.
    Variants {
        model: frame.mounted && frame.host.barRendered ? ["top", "bottom"] : []
        PanelWindow {
            id: pair
            required property string modelData
            readonly property bool above: modelData === "top"
            screen: frame.host.screen
            anchors { top: pair.above; bottom: !pair.above; left: true; right: true }
            margins.left: frame.edge === "left" ? frame.host.reservedZoneExtent : frame.rim
            margins.right: frame.edge === "right" ? frame.host.reservedZoneExtent : frame.rim
            margins.top: frame.edge === "top" ? frame.host.reservedZoneExtent : frame.rim
            margins.bottom: frame.rim
            implicitHeight: frame.radius
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "atlas-spine-corners"
            mask: Region {}
            Repeater {
                model: 2
                delegate: Shape {
                    required property int index
                    width: frame.radius
                    height: width
                    x: index ? pair.width - width : 0
                    transform: Scale {
                        origin.x: frame.radius / 2
                        origin.y: frame.radius / 2
                        xScale: index ? -1 : 1
                        yScale: pair.above ? 1 : -1
                    }
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: BarRoles.wash[frame.host.vertical ? (pair.above ? 0 : 4) : index * 4]
                        PathSvg {
                            readonly property int r: frame.radius
                            path: "M0 0 H" + r + " A" + r + " " + r + " 0 0 0 0 " + r + " Z"
                        }
                    }
                }
            }
        }
    }
}
