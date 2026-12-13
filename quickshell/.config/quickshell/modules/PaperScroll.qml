import QtQuick

Item {
    id: scroll

    default property alias sheetData: pageItem.data
    property alias page: pageItem
    property bool scrollEnabled: AppearanceStyle.paper
    property int edge: Qt.TopEdge
    property bool managed: false
    property bool homeMotion: false
    property bool extended: !managed
    property bool closing: false
    property real progress: extended ? 1 : 0
    readonly property real reveal: scrollEnabled ? Math.max(0, Math.min(1, progress)) : 1
    readonly property bool horizontal: edge === Qt.LeftEdge || edge === Qt.RightEdge
    readonly property bool backwards: edge === Qt.RightEdge || edge === Qt.BottomEdge
    readonly property real rollAngle: edge === Qt.LeftEdge ? -90 : edge === Qt.RightEdge ? 90
        : edge === Qt.BottomEdge ? 180 : 0
    readonly property real sheetLength: horizontal ? width : height
    readonly property real sheetSpan: horizontal ? height : width
    readonly property real fullRoll: Math.min(48, sheetSpan * 0.18, sheetLength * 0.22)
    readonly property real flatten: {
        const t = Math.max(0, Math.min(1, (reveal - 0.86) / 0.14));
        return t * t * (3 - 2 * t);
    }
    readonly property real windingRadius: Math.sqrt(1 - 0.88 * reveal)
    readonly property real curl: fullRoll * windingRadius * (1 - flatten)
    readonly property real front: curl / 2 + (sheetLength - curl) * reveal
    // The sheet joins the back of the leading curl at its tangent.
    readonly property real exposed: reveal > 0 ? Math.max(0, front - curl * 0.19) : 0
    signal dismissed()

    readonly property Item viewport: Item {
        id: opening
        parent: scroll
        x: scroll.horizontal && scroll.backwards ? scroll.width - width : 0
        y: !scroll.horizontal && scroll.backwards ? scroll.height - height : 0
        width: scroll.horizontal ? scroll.exposed : scroll.width
        height: scroll.horizontal ? scroll.height : scroll.exposed
        clip: scroll.reveal < 1
        visible: scroll.reveal > 0

        Item {
            id: pageItem
            // The opening moves while the page and its controls stay put.
            x: -opening.x
            y: -opening.y
            width: scroll.width
            height: scroll.height
        }
    }

    // Draw both coils in top-opening coordinates, then turn them toward the source edge.
    readonly property Item rollers: Item {
        id: rollers
        parent: scroll
        width: scroll.sheetSpan
        height: scroll.sheetLength
        x: scroll.backwards ? scroll.width : 0
        y: scroll.edge === Qt.LeftEdge || scroll.edge === Qt.BottomEdge ? scroll.height : 0
        clip: true
        visible: scroll.reveal > 0 && scroll.reveal < 1
        opacity: Math.min(1, scroll.reveal * 35)
        transform: Rotation { angle: scroll.rollAngle }
        PaperCoil {
            width: rollers.width
            height: scroll.fullRoll * 0.50 * (1 - scroll.flatten)
        }

        PaperCoil {
            width: rollers.width
            height: scroll.curl
            y: scroll.front - height / 2
            travel: scroll.front
            // Integrate distance / radius as paper leaves the roll.
            winding: 4 * scroll.sheetLength * (1 - scroll.windingRadius) / Math.max(1, 0.88 * scroll.fullRoll)
        }
    }

    function dismiss() {
        if (closing) return;
        if ((!scrollEnabled && !homeMotion) || !Motion.motionEnabled || progress === 0) {
            dismissed();
            return;
        }
        closing = true;
        extended = false;
        completion.restart();
    }

    Component.onCompleted: if (managed) Qt.callLater(() => { if (!closing) extended = true; })

    Behavior on progress {
        enabled: scroll.managed && (scroll.scrollEnabled || scroll.homeMotion) && Motion.motionEnabled
        NumberAnimation {
            duration: scroll.closing ? Motion.spatialOutDuration : Motion.spatialInDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: scroll.closing ? Motion.spatialOutReverseEasing : Motion.spatialInEasing
        }
    }

    readonly property Timer completionTimer: Timer {
        id: completion
        interval: Motion.spatialOutDuration
        onTriggered: scroll.dismissed()
    }
}
