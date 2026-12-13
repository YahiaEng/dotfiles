import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

Item {
    id: preview
    required property string entryKey
    required property string kind
    property string result: ""
    Process {
        running: true
        command: [LauncherState.clipboardHelper, preview.kind, preview.entryKey]
        stdout: StdioCollector {
            onStreamFinished: preview.result = preview.kind === "text" ? JSON.parse(text || '""') : text.trim()
        }
    }
    Image {
        anchors.fill: parent
        cache: false
        source: preview.kind === "text" ? "" : preview.result
        fillMode: Image.PreserveAspectFit
    }
    ShellText {
        anchors.fill: parent
        visible: preview.kind === "text"
        text: visible ? preview.result : ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        color: Colours.onSurface
    }
}
