import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Column {
    id: panel
    spacing: Design.spacingXs
    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-eq"
    property var routing: ({
            streams: [],
            devices: [],
            gains: []
        })
    property string message: ""
    property var selectedStream: ""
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
                panel.message = "PipeWire playback is unavailable";
                return;
            }
            try {
                const state = JSON.parse(result.text);
                panel.routing = state;
                if (!state.streams.some(s => s.id === panel.selectedStream))
                    panel.selectedStream = state.route || state.streams[0]?.id || "";
                if (!state.devices.some(s => s.name === panel.selectedOutput))
                    panel.selectedOutput = state.output;
            } catch (error) {
                panel.message = "Could not read audio routing";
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
    Row {
        width: parent.width
        ComboBox {
            palette: AtlasPalette {}
            width: parent.width / 2
            model: panel.routing.streams
            textRole: "name"
            valueRole: "id"
            displayText: currentIndex < 0 ? "No playback stream" : currentText
            currentIndex: panel.routing.streams.findIndex(s => s.id === panel.selectedStream)
            Accessible.name: "Playback stream"
            onActivated: panel.selectedStream = currentValue
        }
        ComboBox {
            palette: AtlasPalette {}
            width: parent.width / 2
            model: panel.routing.devices
            textRole: "label"
            valueRole: "name"
            currentIndex: panel.routing.devices.findIndex(s => s.name === panel.selectedOutput)
            Accessible.name: "Output device"
            onActivated: panel.selectedOutput = currentValue
        }
    }
    Row {
        AtlasButton {
            text: "Route"
            enabled: !!panel.selectedStream && !!panel.selectedOutput && !request.running
            onClicked: panel.apply(["route", panel.selectedStream, panel.selectedOutput])
        }
        AtlasButton {
            text: panel.routing.enabled ? "Bypass" : "Bypassed"
            enabled: !!panel.routing.enabled && !request.running
            onClicked: panel.apply(["bypass"])
        }
        AtlasButton {
            text: "Flat"
            enabled: !!panel.routing.route && !request.running
            onClicked: panel.apply(["flat"])
        }
        AtlasButton {
            text: "Refresh"
            onClicked: panel.refresh()
        }
    }
    Row {
        width: parent.width
        visible: !!panel.routing.route
        Repeater {
            model: panel.frequencies
            Column {
                required property string modelData
                required property int index
                width: panel.width / 10
                Slider {
                    id: gain
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    height: 82
                    orientation: Qt.Vertical
                    from: -12
                    to: 12
                    stepSize: 1
                    enabled: !request.running
                    Accessible.name: parent.modelData + " Hz gain"
                    value: panel.routing.gains[parent.index] || 0
                    onPressedChanged: if (!pressed && value !== panel.routing.gains[parent.index])
                        panel.apply(["band", String(parent.index), String(value)])
                    Keys.onReleased: if (value !== panel.routing.gains[parent.index])
                        panel.apply(["band", String(parent.index), String(value)])
                    ToolTip.visible: pressed
                    ToolTip.text: value + " dB"
                }
                ShellText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: parent.modelData
                    color: Colours.onSurface
                    font.pixelSize: 11
                }
            }
        }
    }
    ShellText {
        width: parent.width
        visible: text.length > 0
        wrapMode: Text.Wrap
        color: Colours.error
        text: panel.message
    }
}
