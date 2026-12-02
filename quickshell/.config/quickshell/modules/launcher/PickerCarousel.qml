import QtQuick
import "../dashboard"

PathView {
    id: view

    readonly property int itemWidth: Math.max(120, Math.floor(width / 3))
    readonly property int cardWidth: itemWidth - Design.spacingMd * 2
    readonly property int cardHeight: Math.round(cardWidth * 9 / 16)

    anchors.left: parent.left
    anchors.right: parent.right
    height: implicitHeight
    implicitHeight: cardHeight + Design.spacingXl + Design.spacingMd * 2

    // An odd slot count puts the current card at the center of the strip.
    pathItemCount: width >= itemWidth * 3 ? 3 : 1
    cacheItemCount: 4
    snapMode: PathView.SnapToItem
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange

    path: Path {
        startX: 0
        startY: view.height / 2

        PathAttribute {
            name: "itemZ"
            value: 0
        }
        PathLine {
            x: view.width / 2
            relativeY: 0
        }
        PathAttribute {
            name: "itemZ"
            value: 1
        }
        PathLine {
            x: view.width
            relativeY: 0
        }
    }
}
