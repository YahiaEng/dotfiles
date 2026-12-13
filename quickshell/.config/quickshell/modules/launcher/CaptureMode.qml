import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

Item {
    id: root
    signal chosen(var command)
    readonly property string token: LauncherState.mode.startsWith("capture-result-") ? LauncherState.mode.slice(15) : ""
    property string pendingFile: ""
    function discard() {
        if (pendingFile) Quickshell.execDetached([scripts + "atlas-capture", "discard", pendingFile]);
        pendingFile = "";
    }
    onTokenChanged: {
        if (pendingFile !== token) discard();
        pendingFile = token;
    }
    Component.onCompleted: pendingFile = token
    Component.onDestruction: discard()
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"
    readonly property bool recording: RecorderState.active
    property string targets: ""
    readonly property var actions: token ? ["Copy", "Save", "Annotate"] :
        ["Region", "Window", "Display", recording ? "Stop recording" : "Start recording" + (targets ? " · " + targets : "")]
    property int currentIndex: 0
    readonly property int count: actions.length
    implicitHeight: rows.height + (token ? 150 : 0)
    function activate() {
        const i = currentIndex;
        if (token) {
            pendingFile = "";
            chosen([scripts + "atlas-capture", actions[i].toLowerCase(), token]);
        } else if (i === 3) {
            chosen(recording ? [scripts + "record-toggle.sh", "stop"] : [scripts + "record-toggle.sh"]);
        } else {
            chosen([scripts + "atlas-capture", actions[i].toLowerCase()]);
        }
    }
    Process {
        running: !root.token
        command: [root.scripts + "atlas-capture", "targets"]
        stdout: StdioCollector { onStreamFinished: root.targets = text.trim() }
    }
    Image {
        anchors.top: parent.top
        width: parent.width
        height: root.token ? 144 : 0
        sourceSize.height: 288
        fillMode: Image.PreserveAspectFit
        cache: false
        source: root.token ? "file://" + Quickshell.env("XDG_RUNTIME_DIR") + "/atlas-captures/" + root.token + ".png" : ""
    }
    Column {
        id: rows
        anchors.bottom: parent.bottom
        width: parent.width
        Repeater {
            model: root.actions
            Rectangle {
                id: row
                required property int index
                required property string modelData
                width: rows.width
                height: 40
                radius: 8
                color: root.currentIndex === index ? Colours.surfaceVariant : "transparent"
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    text: row.modelData
                    color: Colours.onSurface
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { root.currentIndex = row.index; root.activate(); }
                }
            }
        }
    }
}
