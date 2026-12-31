import QtQuick
import ".."
import "../dashboard"

Item {
    id: deck
    required property var picker
    required property real frameWidth
    readonly property real frameHeight: frameWidth * .664
    readonly property int wings: picker.width < 551 ? 1 : picker.width < 761 ? 2 : 3
    readonly property int leftCount: Math.min(wings, Math.floor(picker.count / 2))
    readonly property int rightCount: Math.min(wings, Math.floor((picker.count - 1) / 2))
    implicitWidth: frameWidth * 2.71
    implicitHeight: frameHeight * 1.39

    // Keep an unwrapped frame number so a step across the end is one pitch.
    // Interruptions start at the actual sub-frame position, even on reversal.
    property int destination: picker.currentIndex
    property real position: picker.currentIndex
    property real origin: 0
    readonly property bool moving: pull.running || follow.running

    function align() {
        pull.stop();
        follow.stop();
        destination = picker.currentIndex;
        position = destination;
    }
    function move(steps) {
        const interrupted = moving;
        pull.stop();
        follow.stop();
        if (!Motion.motionEnabled) {
            align();
            return;
        }
        destination += steps;
        origin = position;
        if (interrupted) {
            // Keep up with repeated input without replaying the initial acceleration.
            follow.from = position;
            follow.to = destination;
            follow.restart();
        } else {
            pull.restart();
        }
    }
    QtObject {
        id: transport
        property real phase: 0
        onPhaseChanged: {
            const t = Math.min(1, phase / .83);
            const travel = t < 1 ? 1.008 * (1 - (1 - t) ** 3 * (1 + 3 * t))
                : 1 + .008 * ((1 - phase) / .17) ** 2;
            deck.position = deck.origin + (deck.destination - deck.origin) * travel;
        }
    }
    NumberAnimation {
        id: pull
        target: transport
        property: "phase"
        from: 0
        to: 1
        duration: Math.round(Motion.standardSlowDuration * 31 / 30)
    }
    NumberAnimation {
        id: follow
        target: deck
        property: "position"
        duration: Motion.spatialOutDuration
        easing.type: Easing.OutCubic
    }
    Component.onCompleted: align()

    // Recycle only the off-screen cell. The artwork, holes and serial move as one.
    function slot(index, pool) {
        const first = Math.round(position) - Math.floor(pool / 2);
        return first + ((index - first) % pool + pool) % pool;
    }
    component Frame: Item {
        id: cell
        required property int number
        readonly property int serial: deck.picker.wrap(number)
        readonly property string entry: deck.picker.filtered[serial] || ""
        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("../../assets/film-header.svg")
            sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
            sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
        }
        WallpaperTile {
            x: cell.width * .024
            y: parent.height * .09
            width: parent.width - 2 * x
            height: parent.height * .785
            picker: deck.picker
            entry: cell.entry
            detailed: cell.number === deck.destination
        }
        Item {
            anchors.bottom: parent.bottom
            x: parent.width * .03
            width: parent.width - 2 * x
            height: parent.height * .125
            Text {
                anchors { left: parent.left; right: code.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: "▸ " + deck.picker.collection(cell.entry).toUpperCase()
                color: Colours.filmStamp
                font: sequence.font
                elide: Text.ElideRight
            }
            Image {
                id: code
                anchors { right: sequence.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: cell.width * .18
                height: cell.height * .05
                source: Qt.resolvedUrl("../../assets/film-barcode.svg")
            }
            Text {
                id: sequence
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: String(cell.serial + 1).padStart(2, "0") + " / " + deck.picker.count
                color: Colours.filmStamp
                font.family: "IBM Plex Mono"
                font.weight: Font.DemiBold
                font.pixelSize: Math.max(10, Math.round(cell.width * .031))
            }
        }
    }

    Repeater {
        model: deck.wings * 2 + 3
        Rectangle {
            id: side
            required property int index
            readonly property int number: deck.slot(index, deck.wings * 2 + 3)
            readonly property real offset: number - deck.position
            readonly property real depth: Math.abs(offset)
            readonly property real pitch: deck.wings === 3 ? .49 : deck.wings === 2 ? .46 : .42
            readonly property real shift: depth < 1 ? depth * pitch : pitch + (depth - 1) * (deck.wings === 3 ? .23 : .19)
            width: deck.frameWidth * .63
            height: deck.frameHeight
            x: (deck.width - width) / 2 + Math.sign(offset) * shift * deck.frameWidth
            y: (deck.height - height) / 2 + (.015 * depth * depth - .005) * height
            z: -depth
            rotation: offset * 4.8
            scale: .92 - .05 * depth
            opacity: Math.min(1, Math.max(0, 1 + (offset < 0 ? deck.leftCount : deck.rightCount) - depth))
            visible: opacity > 0 && depth > .01
            color: Colours.filmStock
            border.color: Colours.filmEdge
            radius: deck.frameWidth * .014
            FilmShadow {
                anchors.fill: parent
                extent: 16
                drop: 6
                opacity: .60
                z: -1
            }
            Image {
                anchors.fill: parent
                source: Qt.resolvedUrl("../../assets/film-edge.svg")
                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
            }
            WallpaperTile {
                id: sideFrame
                picker: deck.picker
                entry: deck.picker.filtered[deck.picker.wrap(side.number)] || ""
                x: parent.width * .0375
                y: parent.height * .09
                width: parent.width - 2 * x
                height: parent.height * .785
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            ThemedToolTip { visible: hover.hovered && !deck.moving; text: deck.picker.collection(sideFrame.entry) + " · " + deck.picker.title(sideFrame.entry) }
            TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: deck.picker.shift(side.number - deck.destination) }
        }
    }

    FilmShadow {
        anchors.fill: gate
        extent: 30
        drop: 12
        opacity: .70
    }
    Rectangle {
        id: gate
        width: deck.frameWidth
        height: deck.frameHeight
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -height * .09
        radius: width * .014
        color: Colours.filmStock
        border.color: Colours.filmEdge
        clip: true
        Repeater {
            model: 3
            Frame {
                required property int index
                number: deck.slot(index, 3)
                width: gate.width
                height: gate.height
                x: (number - deck.position) * width
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: deck.picker.inspect() }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        property real remainder: 0
        onWheel: event => {
            const delta = event.angleDelta.y || event.angleDelta.x;
            if (delta * remainder < 0 || event.phase === Qt.ScrollBegin) remainder = 0;
            remainder += delta;
            const steps = Math.trunc(remainder / 120);
            if (steps) {
                remainder -= steps * 120;
                deck.picker.shift(-steps);
            }
        }
    }
    DragHandler {
        target: null
        property int steps: 0
        onActiveChanged: if (active) steps = 0
        onActiveTranslationChanged: {
            if (!active) return;
            const next = Math.round(-activeTranslation.x / Math.max(52, deck.frameWidth * .32));
            if (next !== steps) deck.picker.shift(next - steps);
            steps = next;
        }
    }
}
