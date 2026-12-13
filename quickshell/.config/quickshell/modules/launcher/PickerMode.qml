// Shared list for bar orientation and the recording audio choice.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "."
import "../dashboard"

Item {
    id: root

    width: parent ? parent.width : 0
    implicitHeight: Math.min(320, Math.max(root.count, 1) * 40)

    required property string pickerId
    property var dismissCallback: null

    readonly property bool _isRecordAudio: pickerId === "recordaudio"
    readonly property bool isLogoPicker: pickerId === "fastfetchlogo"
    readonly property string logoScript: Quickshell.env("HOME") + "/.config/hypr/scripts/fastfetch-logo-picker.sh"
    readonly property var shown: values.map((value, index) => ({ value, label: displays[index] }))
        .filter(entry => !isLogoPicker || entry.label.toLowerCase().includes(LauncherState.query.trim().toLowerCase()))

    onShownChanged: currentIndex = Math.min(Math.max(0, currentIndex), Math.max(0, count - 1))

    Process {
        running: root.isLogoPicker
        command: [root.logoScript, "--menu"]
        stdout: StdioCollector { id: logoOutput }
        onExited: code => {
            if (code !== 0) return;
            const values = logoOutput.text.trim().split("\n");
            const saved = values.shift();
            root.displays = values.map(name => name.replace(/_/g, " ").replace(/^./, letter => letter.toUpperCase()));
            root.values = values;
            root.currentIndex = Math.max(0, values.indexOf(saved));
        }
    }

    // Parallel display labels and command values.
    property var displays: []
    property var values: []
    property int currentIndex: 0
    readonly property int count: shown.length

    // Keep the command alive after the launcher dismisses.
    function activate() {
        if (!root.isLogoPicker && !root._isRecordAudio && AppearanceStyle.desktop !== "atlas") {
            root.dismissCallback();
            return;
        }
        const value = root.shown[root.currentIndex]?.value;
        if (value === undefined)
            return;
        const home = Quickshell.env("HOME");
        let command;
        if (root.isLogoPicker)
            command = [root.logoScript, "--set", value];
        else if (root._isRecordAudio)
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
    readonly property var _barValues: ["horizontal", "vertical"]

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
        if (root.isLogoPicker) return;
        if (root._isRecordAudio) {
            root.displays = root._audioDisplays;
            root.values = root._audioValues;
            root.currentIndex = 0;
        } else {
            root.values = AppearanceStyle.manifest.orientations || root._barValues;
            root.displays = root.values.map(value => value === "vertical" ? "Vertical" : "Horizontal");
            root.currentIndex = Math.max(0, root.values.indexOf(BarEntryModel.orientation));
        }
    }

    ListView {
        id: pickerListView
        anchors.fill: parent
        clip: true
        interactive: false
        model: root.shown
        currentIndex: root.currentIndex

        delegate: Rectangle {
            id: pickerDelegate
            required property var modelData
            required property int index

            width: pickerListView.width
            height: 40
            radius: 8
            color: root.currentIndex === pickerDelegate.index ? Colours.surfaceVariant : "transparent"

            ShellText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 12
                text: pickerDelegate.modelData.label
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
