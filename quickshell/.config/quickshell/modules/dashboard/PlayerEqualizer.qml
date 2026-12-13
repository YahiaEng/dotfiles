import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Column {
    id: panel
    spacing: Design.spacingXs
    readonly property bool compact: width < 370
    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-eq"
    property var routing: ({
            streams: [],
            devices: [],
            gains: []
        })
    property string message: ""
    property string queryError: ""
    property var player: null
    property bool followPlayer: true
    onPlayerChanged: { followPlayer = true; selectStream(); }
    function selectStream() {
        const streams = routing.streams;
        const identity = (player?.identity || "").toLowerCase();
        const match = identity ? streams.find(s => s.name.toLowerCase() === identity) : null;
        if (followPlayer && match) selectedStream = match.id;
        else if (!streams.some(s => s.id === selectedStream))
            selectedStream = routing.route || streams[0]?.id || "";
    }
    property var selectedStream: ""
    readonly property var currentStream: routing.streams.find(s => s.id === selectedStream)
    readonly property bool controlsSelectedRoute: currentStream?.equalized === true && routing.route === selectedStream
    property string selectedOutput: ""
    readonly property var frequencies: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    function refresh() {
        if (!request.running)
            query.running = true;
    }
    function apply(args) {
        if (request.running)
            return;
        message = "";
        request.command = [helper].concat(args);
        request.running = true;
    }
    Process {
        id: query
        command: [panel.helper, "status"]
        stdout: StdioCollector {
            id: result
        }
        onExited: code => {
            if (code !== 0) {
                panel.routing = { streams: [], devices: [], gains: [] };
                panel.queryError = "PipeWire playback is unavailable";
                return;
            }
            try {
                const state = JSON.parse(result.text);
                panel.routing = state;
                panel.queryError = "";
                panel.selectStream();
                if (!state.devices.some(s => s.name === panel.selectedOutput))
                    panel.selectedOutput = state.output;
            } catch (error) {
                panel.queryError = "Could not read audio routing";
            }
        }
    }
    Process {
        id: request
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (code !== 0)
                panel.message = errors.text.trim() || "Audio routing failed";
            panel.refresh();
        }
    }
    Process {
        command: ["pactl", "subscribe"]
        running: panel.visible
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("on sink ") || line.includes("on sink-input "))
                    changed.restart();
            }
        }
    }
    Timer {
        id: changed
        interval: 250
        onTriggered: panel.refresh()
    }
    Component.onCompleted: refresh()

    Rectangle {
        width: parent.width; height: panel.compact ? 222 : 115; radius: AppearanceStyle.controlRadius(11)
        color: Colours.surfaceContainerHigh
        Row {
            anchors.fill: parent; anchors.margins: 8; spacing: 2
            Column {
                width: 30
                spacing: 8
                Repeater {
                    model: panel.compact ? 2 : 1
                    Column {
                        height: 99
                        Repeater {
                            model: ["+12", "0 dB", "−12"]
                            ShellText { required property string modelData; height: 30; verticalAlignment: Text.AlignVCenter; text: modelData; font.pixelSize: 10; color: Colours.onSurfaceVariant }
                        }
                    }
                }
            }
            Grid {
                id: bands
                width: parent.width - 32
                columns: panel.compact ? 5 : 10
                columnSpacing: 2
                rowSpacing: 8
                Repeater {
                    model: panel.frequencies
                    Column {
                        id: band
                        required property string modelData
                        required property int index
                        width: (bands.width - (bands.columns - 1) * bands.columnSpacing) / bands.columns
                        height: 99
                        Slider {
                            id: gain
                            width: parent.width; height: 82; orientation: Qt.Vertical
                            from: -12; to: 12; stepSize: 1; topPadding: 6; bottomPadding: 6
                            enabled: panel.controlsSelectedRoute && !request.running
                            Accessible.name: band.modelData + " Hz gain"
                            value: panel.routing.gains[band.index] || 0
                            function commit() {
                                if (enabled && value !== panel.routing.gains[band.index])
                                    panel.apply(["band", String(band.index), String(value)])
                            }
                            onPressedChanged: if (!pressed) commit()
                            Keys.onReleased: commit()
                            background: Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: gain.topPadding; height: gain.availableHeight; width: 4; radius: AppearanceStyle.controlRadius(2)
                                color: Colours.outlineVariant
                                Rectangle {
                                    width: parent.width; radius: AppearanceStyle.controlRadius(2)
                                    y: Math.min(0.5, gain.visualPosition) * parent.height
                                    height: Math.abs(gain.visualPosition - 0.5) * parent.height
                                    color: Colours.primary
                                }
                            }
                            handle: Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: gain.topPadding + gain.visualPosition * (gain.availableHeight - height)
                                width: Math.min(22, gain.width - 2); height: 11; radius: AppearanceStyle.controlRadius(4)
                                color: gain.enabled ? Colours.primary : Colours.onSurfaceVariant
                                Rectangle { anchors.centerIn: parent; width: parent.width - 8; height: 1; color: Colours.surface }
                            }
                            ThemedToolTip {
                                visible: gain.pressed
                                text: gain.value + " dB"
                                delay: 0
                            }
                        }
                        ShellText {
                            anchors.horizontalCenter: parent.horizontalCenter; text: band.modelData
                            color: Colours.onSurfaceVariant; font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
    Flow {
        width: parent.width; spacing: 5
        AudioRoutePicker {
            fieldLabel: "Playback stream"; width: panel.compact ? parent.width : (parent.width - 5) / 2
            model: panel.routing.streams; textRole: "name"; valueRole: "id"
            displayText: currentIndex < 0 ? "No playback stream" : currentText
            currentIndex: panel.routing.streams.findIndex(s => s.id === panel.selectedStream)
            onActivated: { panel.followPlayer = false; panel.selectedStream = currentValue; }
        }
        AudioRoutePicker {
            fieldLabel: "Output device"; width: panel.compact ? parent.width : (parent.width - 5) / 2
            model: panel.routing.devices; textRole: "label"; valueRole: "name"
            displayText: currentIndex < 0 ? "No output device" : currentText
            currentIndex: panel.routing.devices.findIndex(s => s.name === panel.selectedOutput)
            onActivated: panel.selectedOutput = currentValue
        }
    }
    ShellText {
        width: parent.width
        visible: !!panel.currentStream
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.pixelSize: 13
        color: Colours.onSurface
        text: panel.currentStream ? panel.currentStream.name + " → " + (panel.currentStream.destination || "Output unavailable")
            + (panel.currentStream.equalized ? " · EQ active" : "") : ""
    }
    Flow {
        width: parent.width
        spacing: 5
        SurfaceAction {
            text: panel.routing.route === panel.selectedStream && panel.routing.output === panel.selectedOutput && panel.routing.route ? "Stream routed" : "Apply to stream"; enabled: !!panel.selectedStream && !!panel.selectedOutput && !request.running
            onClicked: panel.apply(["route", panel.selectedStream, panel.selectedOutput])
        }
        SurfaceAction { text: "Bypass"; enabled: !!panel.routing.enabled && !request.running; onClicked: panel.apply(["bypass"]) }
        Repeater {
            model: ["Flat", "Warm", "Vocal", "Bright"]
            SurfaceAction {
                required property string modelData
                text: modelData; enabled: panel.controlsSelectedRoute && !request.running
                onClicked: panel.apply(modelData === "Flat" ? ["flat"] : ["preset", modelData.toLowerCase()])
            }
        }
    }
    ShellText { width: parent.width; visible: !!text; wrapMode: Text.Wrap; color: Colours.error; text: panel.queryError || panel.message }
}
