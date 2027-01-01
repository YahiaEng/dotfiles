import QtQuick
import QtQuick.Shapes
import "../"

Item {
    id: gauge
    property color paper: BarRoles.surfaceColour
    readonly property color ink: BarRoles.batteryInk(paper, BarBattery.percent, BarBattery.charging, BarBattery.plugged)
    implicitWidth: 24
    implicitHeight: implicitWidth * 18 / 26
    Accessible.role: Accessible.ProgressBar
    Accessible.name: "Battery " + BarBattery.label + ", " + BarBattery.status

    Item {
        width: 26; height: 18
        anchors.centerIn: parent
        scale: gauge.width / width
        Rectangle {
            x: 0; y: 2; width: 23; height: 14; radius: 4
            border.width: 1.6
            border.color: gauge.ink
            color: "transparent"
        }
        Rectangle {
            x: 24; y: 6; width: 2; height: 6; radius: 1
            color: gauge.ink
        }
        Rectangle {
            x: 3; y: 5; height: 8; radius: 1.5
            width: 17 * Math.max(0, BarBattery.percent) / 100
            color: gauge.ink
        }
        Shape {
            anchors.fill: parent
            visible: BarBattery.charging || BarBattery.plugged
            preferredRendererType: Shape.CurveRenderer
            readonly property string plug: "M9 4 V7 M14 4 V7 M8 7 H15 V9 Q15 12 11.5 12 Q8 12 8 9 Z M11.5 12 V14"
            id: badge
            // A contrasting backing keeps the plug legible when the fill
            // is low or cuts through the middle of the symbol.
            ShapePath {
                strokeColor: gauge.ink
                strokeWidth: 3.4
                fillColor: gauge.ink
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: BarBattery.charging ? "" : badge.plug }
            }
            ShapePath {
                strokeColor: gauge.paper
                strokeWidth: BarBattery.charging ? 1 : 1.8
                fillColor: BarBattery.charging ? gauge.ink : "transparent"
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: BarBattery.charging ? "M14 1 L6 10 H11 L9 17 L17 7 H12 Z"
                        : badge.plug
                }
            }
        }
    }
}
