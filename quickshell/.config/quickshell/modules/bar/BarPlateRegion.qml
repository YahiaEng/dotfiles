import QtQuick
import Quickshell

Region {
    required property var plate
    required property bool vertical
    required property real barWidth
    required property bool barRendered

    readonly property bool active: !!plate && barRendered

    x: active ? Math.floor(vertical ? barWidth - plate.depth : plate.first) : 0
    y: active ? Math.floor(vertical ? plate.first : (plate.offset ?? 0)) : 0
    width: active ? Math.ceil(vertical ? plate.depth : plate.last - plate.first) : 0
    height: active ? Math.ceil(vertical ? plate.last - plate.first : plate.depth) : 0
    topLeftRadius: active ? Math.max(0, plate.corners[vertical ? 3 : 0]) : 0
    topRightRadius: active ? Math.max(0, plate.corners[vertical ? 0 : 1]) : 0
    bottomRightRadius: active ? Math.max(0, plate.corners[vertical ? 1 : 2]) : 0
    bottomLeftRadius: active ? Math.max(0, plate.corners[vertical ? 2 : 3]) : 0
}
