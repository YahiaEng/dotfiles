import QtQuick
import QtQuick.Controls
import Quickshell
import "../"

FocusScope {
    id: orbit
    palette: AtlasPalette {}

    required property var backend
    readonly property var hostScreen: orbit.QsWindow.window?.screen
    property string day: ""
    readonly property var hours: backend ? backend.hoursForDay(day) : []
    property int selected: 0
    property real focusTarget: 0
    property real focusPosition: focusTarget
    onSelectedChanged: {
        if (!hours.length) {
            focusTarget = 0;
            return;
        }
        const count = hours.length;
        const offset = ((selected - focusTarget) % count + count) % count;
        focusTarget += offset > count / 2 ? offset - count : offset;
    }
    Behavior on focusPosition {
        enabled: Motion.motionEnabled && !orbit.compact && !Prefs.getValue("appearance.staticArtwork")
        NumberAnimation {
            duration: Motion.spatialMoveDuration
            easing.type: Easing.OutCubic
        }
    }
    readonly property var current: hours[selected] ?? null
    readonly property bool compact: width < 420
    readonly property bool rotate: Prefs.getValue("weather.rotate") && !compact && !Prefs.getValue("appearance.staticArtwork")
    property real phase: 0
    readonly property bool today: !day || day === backend?.placeTime.slice(0, 10)
    implicitHeight: compact ? 118 : 206
    onHoursChanged: selected = Math.min(selected, Math.max(0, hours.length - 1))
    onVisibleChanged: if (!visible)
        phase = 0
    onDayChanged: {
        selected = 0;
        phase = 0;
    }
    function step(n) {
        if (hours.length)
            selected = (selected + n + hours.length) % hours.length;
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    DragHandler {
        target: null
        yAxis.enabled: false
        onActiveChanged: if (!active && Math.abs(translation.x) > 24)
            orbit.step(translation.x < 0 ? 1 : -1)
    }
    NumberAnimation on phase {
        from: 0
        to: 2 * Math.PI
        duration: Design.forecastOrbitPeriod
        loops: Animation.Infinite
        running: orbit.visible && orbit.rotate && orbit.hours.length > 1
    }
    Item {
        width: parent.width
        height: parent.height - controls.height
        Repeater {
            model: orbit.hours
            Rectangle {
                id: card
                required property int index
                required property var modelData
                readonly property real angle: Math.PI / 2 + (index - orbit.focusPosition) * 2 * Math.PI / orbit.hours.length + (orbit.rotate ? (orbit.today ? 0.13 * Math.sin(orbit.phase) : orbit.phase) : 0)
                readonly property real depth: (Math.sin(angle) + 1) / 2
                readonly property int pageIndex: Math.floor(orbit.selected / 4)
                visible: !orbit.compact || Math.floor(index / 4) === pageIndex
                width: orbit.compact ? parent.width / Math.min(4, orbit.hours.length) - 2 : 74
                height: orbit.compact ? 62 : 54
                x: orbit.compact ? (index % 4) * (width + 2) : (parent.width - width) * (0.5 + 0.49 * Math.cos(angle))
                y: orbit.compact ? 0 : (parent.height - height) * depth
                scale: orbit.compact ? 1 : 0.72 + 0.28 * depth
                z: depth
                radius: AppearanceStyle.controlRadius(12)
                color: index === orbit.selected ? Colours.primaryContainer : Colours.surfaceContainerHigh
                border.color: index === orbit.selected ? Colours.primary : Colours.outline
                Column {
                    anchors.centerIn: parent
                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: orbit.backend.formatHourLabel(card.modelData.time)
                        font.pixelSize: Design.fontLabel
                        color: Colours.onSurface
                    }
                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: orbit.backend.formatTemperature(card.modelData.temperature)
                        font.weight: Font.DemiBold
                        color: Colours.onSurface
                    }
                }
                TapHandler {
                    onTapped: {
                        orbit.selected = card.index;
                        orbit.forceActiveFocus();
                    }
                }
            }
        }
        Column {
            visible: !orbit.compact
            anchors.centerIn: parent
            ShellText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: orbit.backend ? orbit.backend.placeTime.slice(11, 16) : ""
                color: Colours.onSurface
                fontRole: "heading"
                font.pixelSize: Design.fontHeading
            }
            ShellText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: orbit.current?.label ?? ""
                color: Colours.onSurfaceVariant
                font.pixelSize: Design.fontLabel
            }
        }
    }
    ShellText {
        visible: orbit.compact
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: controls.top
        text: orbit.current?.label ?? "No hourly forecast"
        color: Colours.onSurfaceVariant
    }
    Row {
        id: controls
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4
        SurfaceAction { glyph: "chevron_left"; hint: "Previous forecast"; enabled: orbit.hours.length > 1; onClicked: orbit.step(-1) }
        ShellText {
            visible: !orbit.compact && !!orbit.current
            anchors.verticalCenter: parent.verticalCenter
            text: orbit.current ? orbit.backend.formatHourLabel(orbit.current.time) : ""
            color: Colours.onSurface
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        SurfaceAction { glyph: "chevron_right"; hint: "Next forecast"; enabled: orbit.hours.length > 1; onClicked: orbit.step(1) }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 16; color: Colours.outlineVariant }
        SurfaceAction {
            visible: !orbit.compact
            glyph: orbit.rotate ? "pause" : "play_arrow"
            hint: orbit.rotate ? "Pause rotation" : "Rotate forecast"
            enabled: !Prefs.getValue("appearance.staticArtwork")
            onClicked: Prefs.setValue("weather.rotate", !orbit.rotate)
        }
        SurfaceAction {
            visible: DesktopLayout.enabled(orbit.hostScreen, "weather")
            glyph: "open_with"; hint: "Position floating forecast"
            onClicked: DesktopLayout.editingOutput = orbit.hostScreen?.name || ""
        }
        SurfaceAction {
            glyph: "push_pin"; emphasized: DesktopLayout.enabled(orbit.hostScreen, "weather")
            hint: emphasized ? "Unpin forecast" : "Pin forecast"
            onClicked: DesktopLayout.update(orbit.hostScreen, "weather", {enabled: !emphasized})
        }
    }
}
