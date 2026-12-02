// Shared list for bar orientation and the recording audio choice.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "."

Item {
    id: root

    width: parent ? parent.width : 0
    height: Math.min(320, Math.max(root.count, 1) * 40)

    required property string pickerId
    property var dismissCallback: null

    readonly property bool _isRecordAudio: root.pickerId === "recordaudio"

    // Parallel display labels and command values.
    property var displays: []
    property var values: []
    property int currentIndex: 0
    readonly property int count: root.displays.length

    // Keep the command alive after the launcher dismisses.
    function activate() {
        const value = root.values[root.currentIndex];
        if (value === undefined)
            return;
        const home = Quickshell.env("HOME");
        let command;
        if (root._isRecordAudio)
            command = [home + "/.config/hypr/scripts/record-toggle.sh", "--audio", value];
        else
            command = [home + "/.config/hypr/scripts/bar-orientation.sh", value];
        AppLaunch.execDetached(command);
        if (typeof root.dismissCallback === "function")
            root.dismissCallback();
    }

    // ── Bar orientation data source (consumer 6) ────────────────────────
    // Same two display labels and slugs `bar-orientation.sh`'s own arrays
    // hold, preselected from the same state file the script writes
    // (`~/.local/state/quickshell/bar-orientation` — the script's own
    // `STATE_FILE`, verified against its source, not the plan text's
    // shorthand path).
    readonly property var _barDisplays: ["Horizontal", "Vertical"]
    readonly property var _barValues: ["horizontal", "vertical"]

    Process {
        id: barOrientationStateProcess
        command: ["cat", Quickshell.env("HOME") + "/.local/state/quickshell/bar-orientation"]
        stdout: StdioCollector {
            id: barOrientationCollector
        }
        onExited: exitCode => {
            const current = exitCode === 0 ? (barOrientationCollector.text || "").trim() : "horizontal";
            const idx = root._barValues.indexOf(current);
            root.displays = root._barDisplays;
            root.values = root._barValues;
            root.currentIndex = idx >= 0 ? idx : 0;
        }
    }

    // ── Record audio data source (consumer 5) ───────────────────────────
    // Same three display labels and device-string mappings
    // `record-toggle.sh`'s own retired `pick_audio()` interactive branch
    // held, moved here unchanged (this task's own plan text). No
    // preselect: this mode is reached only when the stored default is
    // "ask", so there is no "current" audio mode to highlight — opens
    // with Silent (index 0) under the cursor, the least-surprising
    // default for a mode with no persisted state of its own.
    readonly property var _audioDisplays: ["🔇 Silent (no audio)", "🔊 Desktop Audio", "🎙️ Desktop + Mic"]
    readonly property var _audioValues: ["silent", "desktop", "desktop+mic"]

    Component.onCompleted: {
        if (root._isRecordAudio) {
            root.displays = root._audioDisplays;
            root.values = root._audioValues;
            root.currentIndex = 0;
        } else {
            barOrientationStateProcess.running = true;
        }
    }

    ListView {
        id: pickerListView
        anchors.fill: parent
        clip: true
        interactive: false
        model: root.displays
        currentIndex: root.currentIndex

        delegate: Rectangle {
            id: pickerDelegate
            required property string modelData
            required property int index

            width: pickerListView.width
            height: 40
            radius: 8
            color: root.currentIndex === pickerDelegate.index ? Colours.surfaceVariant : "transparent"

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 12
                text: pickerDelegate.modelData
                color: Colours.onSurface
                font.pixelSize: 15
                elide: Text.ElideRight
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.currentIndex = pickerDelegate.index;
                    root.activate();
                }
            }
        }
    }
    // Scroll indicator (quick task 260828-pol). Sibling of the view,
    // never a child: a Flickable/ListView appends Item children to its
    // scrolled contentItem, so a bar declared inside scrolls away.
    ThemedScrollBar {
        flickable: pickerListView
    }
}
