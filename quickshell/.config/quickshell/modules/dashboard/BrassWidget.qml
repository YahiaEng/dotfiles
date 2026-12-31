import QtQuick
import QtQuick.Shapes
import QtQuick.Controls.Basic as Basic
import Quickshell
import ".."

Item {
    id: root
    required property string kind
    required property var weather
    required property bool interactive

    // The plate and all moving parts share the study's 300 × 368 drawing space.
    Item {
        anchors.centerIn: parent
        width: 300
        height: 368
        scale: Math.min(root.width / width, root.height / height)
        Loader {
            anchors.fill: parent
            sourceComponent: root.kind === "brass-clock" ? clockFace
                : root.kind === "brass-weather" ? forecast : hourglass
        }
    }

    component Plate: Image {
        required property string design
        source: Qt.resolvedUrl("../../assets/widgets/brass-" + design + ".png")
        asynchronous: true
        retainWhileLoading: true
        mipmap: true
    }

    component Lettering: Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 220
        height: 32
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: "IBM Plex Serif"
        font.pixelSize: 23
        font.italic: true
        font.weight: Font.DemiBold
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 14
        elide: Text.ElideRight
        color: Colours.brassText
    }
    component Caption: Lettering {
        font.family: "Inter"
        font.pixelSize: 14
        font.italic: false
        font.weight: Font.Medium
        font.letterSpacing: 1.5
        font.capitalization: Font.AllUppercase
        color: Colours.brassLabel
    }
    component Readout: Lettering {
        width: 136
        height: 52
        font.pixelSize: 38
        font.italic: false
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }

    Component {
        id: clockFace
        Plate {
            design: "clock"
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                width: 300
                height: 300
                rotation: clock.date.getHours() * 30 + clock.date.getMinutes() / 2
                ShapePath {
                    strokeColor: Colours.brassInk
                    strokeWidth: 1.7
                    fillColor: Colours.brassGold
                    PathSvg { path: "M150 167L146 156 146 99 141 93 150 74 159 93 154 99 154 156Z" }
                }
                ShapePath {
                    strokeWidth: -1
                    fillColor: Colours.brassInk
                    PathSvg { path: "M150 83L153 91 150 96 147 91Z" }
                }
            }
            Shape {
                preferredRendererType: Shape.CurveRenderer
                width: 300
                height: 300
                rotation: clock.date.getMinutes() * 6
                ShapePath {
                    strokeColor: Colours.brassInk
                    strokeWidth: 1.5
                    fillColor: Colours.brassText
                    PathSvg { path: "M150 174 147 151 148 62 145 56 150 31 155 56 152 62 153 151Z" }
                }
            }
            Rectangle {
                x: 142; y: 142; width: 16; height: 16; radius: 8
                color: Colours.brassGold
                border.width: 2
                border.color: Colours.brassInk
                Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Colours.brassInk }
            }
            Caption { y: 290; width: 128; text: Qt.formatDate(clock.date, "dddd") }
            Lettering { y: 316; text: Qt.formatDate(clock.date, "d MMMM") }
        }
    }

    Component {
        id: forecast
        Plate {
            id: sky
            property int step: 0
            readonly property var hours: root.weather.hourlyWindow.filter(h => h.time.slice(0, 13) > root.weather.placeTime.slice(0, 13))
            readonly property var sample: hours[step - 1] ?? root.weather.current
            readonly property string time: sample?.time || root.weather.placeTime
            function minutes(iso) { return Number(iso.slice(11, 13)) * 60 + Number(iso.slice(14, 16)); }
            design: {
                const sun = root.weather.current;
                if (!sun?.sunrise || !sun.sunset) return sun?.isDay === false ? "night" : "day";
                const now = minutes(time), sunset = minutes(sun.sunset);
                if (Math.abs(now - sunset) <= 35) return "dusk";
                return now < minutes(sun.sunrise) || now > sunset ? "night" : "day";
            }
            onHoursChanged: if (step > hours.length) step = 0
            Readout { y: 226; text: sky.sample ? root.weather.formatTemperature(sky.sample.temperature) : "—" }
            Lettering { y: 274; text: sky.sample?.label || "Forecast unavailable" }
            Caption {
                y: 310
                text: [root.weather.isStale && sky.sample ? "Cached" : "", root.weather.cityLabel,
                    sky.sample ? (sky.step ? sky.time.slice(11, 16) : "Now") : ""].filter(Boolean).join(" · ")
            }
            Text { x: 265; y: 276; visible: sky.hours.length > 0; text: "›"; font.pixelSize: 22; color: Colours.brassGold }
            MouseArea {
                anchors.fill: parent
                enabled: root.interactive && sky.hours.length > 0
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: sky.step = (sky.step + 1) % (sky.hours.length + 1)
                ThemedToolTip { visible: parent.containsMouse; text: sky.step === sky.hours.length ? "Current weather" : "Next hour" }
            }
        }
    }

    Component {
        id: hourglass
        Plate {
            design: "focus"
            id: glass
            readonly property real fraction: FocusSession.active ? FocusSession.remainingFraction : 1
            readonly property real arc: Math.PI * 121
            readonly property real length: (1 - fraction) * (arc + 148)
            Shape {
                preferredRendererType: Shape.CurveRenderer
                anchors.fill: parent
                ShapePath {
                    strokeColor: Colours.brassGold
                    strokeWidth: 3.5
                    fillColor: "transparent"
                    capStyle: ShapePath.FlatCap
                    startX: 29
                    startY: 224
                    PathLine { x: 29; y: 224 - Math.min(74, glass.length) }
                    PathAngleArc {
                        centerX: 150; centerY: 150
                        radiusX: 121; radiusY: 121
                        startAngle: 180
                        sweepAngle: Math.max(0, Math.min(180, 180 * (glass.length - 74) / glass.arc))
                    }
                    PathMove { x: 271; y: 150 }
                    PathLine { x: 271; y: 150 + Math.max(0, glass.length - glass.arc - 74) }
                }
                Sand {
                    startX: 97; startY: 226
                    PathLine { x: 150; y: 226 - (1 - glass.fraction) * 70 }
                    PathLine { x: 203; y: 226 }
                }
            }
            // Clip the fixed bulb at the falling sand level. No per-frame paint loop.
            Item {
                clip: true
                y: 154 - 61 * Math.sqrt(glass.fraction)
                width: 300
                height: 154 - y
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    y: -parent.y
                    width: 300
                    height: 154
                    Sand {
                        PathSvg { path: "M97 80H203Q200 118 159 148Q155 151 155 154H145Q145 151 141 148Q100 118 97 80Z" }
                    }
                }
            }
            Rectangle {
                visible: FocusSession.active && !FocusSession.paused
                x: 149; y: 154; width: 2; height: 70 * glass.fraction + 2
                color: Colours.brassGold
            }
            Caption { y: 232; text: FocusSession.paused ? "Paused" : "Focus" }
            Readout { y: 253; text: FocusSession.active ? FocusSession.display.padStart(5, "0") : "25:00" }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 311
                spacing: 9
                TimerButton {
                    text: !FocusSession.active ? "Start" : FocusSession.paused ? "Resume" : "Pause"
                    onClicked: FocusSession.active ? FocusSession.togglePause() : FocusSession.start(25 * 60000)
                }
                TimerButton {
                    resetButton: true
                    Accessible.name: "Reset focus session"
                    text: "restart_alt"
                    onClicked: if (FocusSession.active) FocusSession.finish()
                    ThemedToolTip { visible: parent.hovered; text: "Reset focus session" }
                }
            }
        }
    }
    component Sand: ShapePath {
        strokeWidth: -1
        fillGradient: LinearGradient {
            x1: 96; y1: 0; x2: 204; y2: 0
            GradientStop { position: 0; color: Colours.brassShadow }
            GradientStop { position: .5; color: Colours.brassText }
            GradientStop { position: 1; color: Colours.brassGold }
        }
    }

    component TimerButton: Basic.Button {
        id: control
        property bool resetButton: false
        enabled: root.interactive
        width: resetButton ? 33 : Math.max(70, implicitContentWidth + 24)
        height: 33
        hoverEnabled: true
        contentItem: Text {
            text: control.text
            color: control.resetButton ? Colours.brassGold : Colours.brassInk
            font.family: control.resetButton ? "Material Symbols Rounded" : "Inter"
            font.pixelSize: control.resetButton ? 22 : 15
            font.weight: control.resetButton ? Font.Normal : Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 15
            color: control.resetButton ? Qt.alpha(Colours.brassGold, control.hovered ? .2 : .02)
                : control.hovered ? Colours.brassText : Colours.brassGold
            border.color: Colours.brassShadow
        }
    }
}
