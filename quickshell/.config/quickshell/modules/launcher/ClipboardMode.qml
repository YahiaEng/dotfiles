import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

Item {
    id: root
    property var dismissCallback
    property var entries: []
    property int currentIndex: 0
    readonly property int count: entries.length + 1
    readonly property var selected: entries[currentIndex]
    implicitHeight: Math.min(360, Math.max(208, count * 44))
    width: parent ? parent.width : 0

    function activate(action = "copy") {
        if (!selected) {
            LauncherState.mode = "clipboardwipe";
            return;
        }
        Quickshell.execDetached([LauncherState.clipboardHelper, action, selected.key]);
        dismissCallback();
    }

    Process {
        id: listing
        command: [LauncherState.clipboardHelper, "list"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = JSON.parse(text || "[]");
                root.currentIndex = Math.min(root.currentIndex, root.count - 1);
            }
        }
    }
    Connections {
        target: LauncherState
        function onClipboardChanged() { listing.running = true; }
    }



    RowLayout {
        anchors.fill: parent
        spacing: 12
        ListView {
            id: list
            Layout.preferredWidth: root.width * 0.45
            Layout.fillHeight: true
            clip: true
            cacheBuffer: 0
            model: root.entries.concat([{key: "", label: "Clear clipboard…"}])
            currentIndex: root.currentIndex
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: 44
                radius: 6
                color: index === root.currentIndex ? Colours.surfaceVariant : "transparent"
                Loader {
                    id: thumb
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: active ? 38 : 0
                    height: 32
                    active: !!row.modelData.image && row.y < list.contentY + list.height && row.y + row.height > list.contentY
                    sourceComponent: ClipboardPreview { entryKey: row.modelData.key; kind: "thumbnail" }
                }
                ShellText {
                    anchors.left: thumb.right
                    anchors.right: parent.right
                    anchors.margins: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: (row.modelData.key.startsWith("pin-") ? "★  " : "") + row.modelData.label
                    textFormat: Text.PlainText
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    color: Colours.onSurface
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.currentIndex = row.index
                    onDoubleClicked: root.activate()
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Repeater {
                    model: root.selected ? [root.selected] : []
                    ClipboardPreview {
                        required property var modelData
                        anchors.fill: parent
                        entryKey: modelData.key
                        kind: modelData.image ? "preview" : "text"
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: childrenRect.height
                spacing: 5
                ClipboardAction { label: root.selected ? "Copy" : "Clear clipboard…"; onTriggered: root.activate() }
                ClipboardAction {
                    visible: !!root.selected
                    label: root.selected?.key.startsWith("pin-") ? "Unpin" : "Pin"
                    onTriggered: LauncherState.changeClipboard(label === "Pin" ? "pin" : "delete", root.selected.key)
                }
                ClipboardAction {
                    visible: !!root.selected && !root.selected.key.startsWith("pin-")
                    label: "Delete"
                    onTriggered: LauncherState.changeClipboard("delete", root.selected.key)
                }
                ClipboardAction {
                    visible: !!root.selected?.image
                    label: "Open in Satty"
                    onTriggered: root.activate("annotate")
                }
            }
        }
    }
}
