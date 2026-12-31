import QtQuick
import QtQuick.Effects
import ".."
import "../dashboard"

Item {
    id: card

    required property var entry
    required property int position
    required property int total
    required property int selection
    required property bool colors
    required property bool current
    required property bool moving
    required property bool compact
    required property real unit
    signal picked()

    readonly property bool selected: position === selection
    readonly property bool cyclic: colors || compact
    readonly property int distance: cyclic
        ? (position - selection + total + Math.floor(total / 2)) % total - Math.floor(total / 2)
        : position - selection
    readonly property bool onRight: distance > 0
    readonly property int reach: compact ? 2 : 5
    readonly property bool inFan: !cyclic || Math.abs(distance) <= reach
    readonly property real offset: cyclic
        ? distance * (colors ? (compact ? 9 : 7) : 15) + Math.sign(distance) * (colors ? 5 : 3.2)
        : (position - (total - 1) / 2) * 15.2 + Math.sign(distance) * 3.3
    readonly property var stock: Colours.pressCovers[entry.id] || Colours.pressCovers.atlas
    readonly property color ink: colors ? entry.palette.onSurface : stock[1]
    readonly property bool mono: !colors && (entry.id === "pixel-quest" || entry.id === "home-computer")
    readonly property bool serif: !colors && entry.id === "paper"

    width: (colors ? 19 : 21) * unit
    height: width / 0.716
    visible: inFan
    z: total - Math.abs(distance)
    x: parent.width / 2 - width / 2 + offset * unit
    y: (parent.height - height) / 2 + unit * (-1.1 + 4.3 * Math.pow(offset / 41, 2)
        + (selected ? -4 : 2.2))
    transform: Translate {
        y: mouse.containsMouse && !card.selected ? -2.2 * card.unit : 0
        Behavior on y { enabled: Motion.motionEnabled; Travel {} }
    }
    rotation: offset * (selected ? 0.14 : 0.31)
    scale: selected ? 1.09 : 1

    // A card that wraps across the seam must not fly through the whole fan.
    component Travel: NumberAnimation {
        duration: Motion.spatialInDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.spatialMoveEasing
    }
    readonly property bool animate: moving && inFan && Motion.motionEnabled
    Behavior on x {
        enabled: card.animate && Math.abs(targetValue - card.x) < card.unit * 30
        Travel {}
    }
    Behavior on y { enabled: card.animate; Travel {} }
    Behavior on rotation { enabled: card.animate; Travel {} }
    Behavior on scale { enabled: card.animate; Travel {} }

    Accessible.role: Accessible.Button
    Accessible.name: entry.label + (current ? ", active" : "")
    Accessible.selected: selected
    Accessible.onPressAction: picked()

    RectangularShadow {
        anchors.fill: parent
        offset: Qt.vector2d(0, card.unit * (card.selected ? 1.2 : 0.56))
        radius: sheet.radius
        blur: card.unit * (card.selected ? 2.6 : 1.4)
        color: Qt.alpha(Colours.shadeBlack, 0.48)
    }

    Rectangle {
        id: sheet
        anchors.fill: parent
        radius: card.unit
        color: card.colors ? card.entry.palette.surface : card.stock[0]
        border.width: 1
        border.color: Qt.alpha(Colours.highlightWhite, 0.24)
        antialiasing: true

        Item {
            id: face
            anchors.fill: parent
            anchors.margins: card.unit * 1.2

            Row {
                id: edition
                anchors.top: parent.top
                width: parent.width
                spacing: card.unit * 0.6
                visible: card.selected

                Text {
                    id: number
                    text: String(card.position + 1).padStart(2, "0") + " / " + card.total
                    font.family: "IBM Plex Mono"
                    font.pixelSize: Math.max(8, card.unit * 0.84)
                    font.weight: Font.DemiBold
                    color: card.ink
                }
                Rectangle {
                    anchors.verticalCenter: number.verticalCenter
                    width: Math.max(0, face.width - number.width - kind.width - 2 * edition.spacing)
                    height: 1
                    color: card.ink
                }
                Text {
                    id: kind
                    text: card.colors ? card.entry.tone.toUpperCase() : "ATLAS SHELL"
                    font: number.font
                    color: card.ink
                }
            }

            Rectangle {
                visible: !card.selected
                x: card.onRight ? parent.width - width : 0
                width: card.unit * (card.colors ? 6 : 12)
                height: 1
                color: Qt.alpha(card.ink, 0.62)
            }

            Text {
                id: title
                anchors.top: parent.top
                anchors.topMargin: card.unit * (card.selected ? 1.9 : 0.6)
                x: card.onRight ? parent.width - width : 0
                width: card.selected ? parent.width : card.unit * (card.colors ? 6.85 : 13.35)
                height: card.unit * (card.colors ? 6.1 : card.mono ? 5.2 : 4.7)
                text: card.mono ? card.entry.label.toUpperCase() : card.entry.label
                font.family: card.mono ? "IBM Plex Mono" : card.serif ? "IBM Plex Serif" : "Inter Display"
                font.weight: card.mono || card.serif ? Font.Bold : Font.ExtraBold
                font.italic: card.serif
                font.letterSpacing: -card.unit * (card.mono ? 0.14 : 0.115)
                font.pixelSize: card.unit * (card.colors ? (card.selected ? 2.48 : 1.23)
                    : card.mono ? (card.selected ? 2.6 : 2.06) : card.selected ? 3.25 : 2.68)
                minimumPixelSize: 5
                fontSizeMode: Text.Fit
                wrapMode: Text.Wrap
                maximumLineCount: 2
                horizontalAlignment: card.onRight ? Text.AlignRight : Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                color: card.ink
            }

            Image {
                visible: !card.colors
                source: !card.colors && Colours.pressCovers[card.entry.id]
                    ? Qt.resolvedUrl("../../assets/press/" + card.entry.id + ".svg") : ""
                anchors.bottom: footer.top
                anchors.bottomMargin: card.unit * (card.selected ? 0.95 : 1.5)
                height: Math.min(width, ySpace)
                readonly property real ySpace: Math.max(0, footer.y - title.y - title.height - card.unit)
                width: card.selected ? face.width : card.unit * 15.5
                x: card.onRight ? parent.width - width : 0
                fillMode: Image.PreserveAspectFit
                sourceSize.width: 540
                sourceSize.height: 540
                mipmap: true
            }

            Column {
                visible: card.colors
                width: face.width
                anchors.verticalCenter: face.verticalCenter
                anchors.verticalCenterOffset: card.unit * 1.6
                spacing: Math.max(1, card.unit * 0.15)
                Repeater {
                    model: card.colors ? card.entry.swatches : []
                    Rectangle {
                        required property string modelData
                        width: face.width
                        height: card.unit * 3.4
                        color: modelData
                    }
                }
            }

            Text {
                id: footer
                anchors.bottom: parent.bottom
                width: parent.width - (stamp.visible ? stamp.width + card.unit * 0.4 : 0)
                color: card.ink
                text: card.colors ? card.entry.palette.primary.toUpperCase() : card.entry.paletteLabel
                font.family: "IBM Plex Mono"
                font.pixelSize: card.unit * (card.colors && !card.selected ? 0.84 : 1)
                font.weight: Font.DemiBold
                horizontalAlignment: card.onRight ? Text.AlignRight : Text.AlignLeft
                elide: Text.ElideRight
            }
            Text {
                id: stamp
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                visible: card.selected
                text: card.current ? "✓ Active" : card.colors ? "Aa" : "✦"
                font: footer.font
                color: card.ink
            }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.picked()
    }
    ThemedToolTip {
        visible: mouse.containsMouse && !card.selected && (card.compact || card.colors)
        text: card.entry.label
    }
}
