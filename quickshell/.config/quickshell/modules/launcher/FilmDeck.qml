import QtQuick
import QtQuick.Effects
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
    property int destination: 0
    property real origin: 0
    property real phase: 1
    readonly property real position: {
        const t = Math.min(1, phase / .83);
        const travel = t < 1 ? 1.008 * (1 - (1 - t) ** 3 * (1 + 3 * t))
            : 1 + .008 * ((1 - phase) / .17) ** 2;
        return origin + (destination - origin) * travel;
    }
    function align() {
        advance.stop();
        destination = picker.currentIndex;
        origin = destination;
        phase = 1;
    }
    function move(steps) {
        const from = position;
        advance.stop();
        destination += steps;
        if (!Motion.motionEnabled || Math.abs(destination - from) > 3.8) {
            align();
            return;
        }
        origin = from;
        phase = 0;
        advance.restart();
    }
    NumberAnimation {
        id: advance
        target: deck
        property: "phase"
        from: 0
        to: 1
        duration: Math.round(Motion.standardSlowDuration * 31 / 30 * Math.min(1.16, Math.max(.56, Math.sqrt(Math.abs(deck.destination - deck.origin)))))
    }
    Component.onCompleted: align()

    // Recycle only the off-screen cell. The artwork, holes and serial move as one.
    function slot(index, pool) {
        const first = Math.round(position) - Math.floor(pool / 2);
        return first + ((index - first) % pool + pool) % pool;
    }
    component Holes: Item {
        required property int count
        Repeater {
            model: parent.count
            Rectangle {
                required property int index
                x: (index + .22) * parent.width / parent.count
                width: parent.width * .56 / parent.count
                height: parent.height
                color: Colours.filmHole
                radius: height * .18
            }
        }
    }
    component Frame: Item {
        id: cell
        required property int number
        property bool central: false
        readonly property int serial: deck.picker.wrap(number)
        readonly property string entry: deck.picker.filtered[serial] || ""
        readonly property real inset: width * (central ? .024 : .0375)
        Holes {
            x: cell.inset
            y: parent.height * .025
            width: parent.width - 2 * x
            height: parent.height * .035
            count: cell.central ? 20 : 12
        }
        WallpaperTile {
            x: cell.inset
            y: parent.height * .09
            width: parent.width - 2 * x
            height: parent.height * .785
            picker: deck.picker
            entry: cell.entry
            detailed: cell.central && cell.number === deck.destination
        }
        Holes {
            visible: !cell.central
            x: cell.inset
            y: parent.height * .923
            width: parent.width - 2 * x
            height: parent.height * .035
            count: 12
        }
        Item {
            visible: cell.central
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
            Row {
                id: code
                anchors { right: sequence.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Repeater {
                    model: Math.floor(cell.width / 20)
                    Rectangle {
                        required property int index
                        height: Math.round(cell.height * .05)
                        width: [1, 3, 1, 2, 1][index % 5]
                        color: Qt.alpha(Colours.filmStamp, index % 3 ? .56 : .85)
                    }
                }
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
            RectangularShadow {
                anchors.fill: parent
                z: -1
                radius: side.radius
                blur: 16
                offset: Qt.vector2d(0, 6)
                color: Qt.alpha(Colours.shadeBlack, .6)
            }
            Frame { id: sideFrame; anchors.fill: parent; number: side.number }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            ThemedToolTip { visible: hover.hovered && !advance.running; text: deck.picker.collection(sideFrame.entry) + " · " + deck.picker.title(sideFrame.entry) }
            TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: deck.picker.shift(side.number - deck.destination) }
        }
    }

    RectangularShadow {
        anchors.fill: gate
        offset: Qt.vector2d(0, 12)
        radius: gate.radius
        blur: 30
        color: Qt.alpha(Colours.shadeBlack, .7)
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
                central: true
                width: gate.width
                height: gate.height
                x: (number - deck.position) * width
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: deck.picker.inspect() }
    }

    WheelHandler {
        property double lastStep: 0
        onWheel: event => {
            const delta = event.angleDelta.y || event.angleDelta.x;
            const now = Date.now();
            if (!delta || now - lastStep < 85) return;
            lastStep = now;
            deck.picker.shift(delta < 0 ? 1 : -1);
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
