import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "."
import "../dashboard"

Item {
    id: root

    width: parent ? parent.width : 0
    implicitHeight: 40 * count + 32

    property var dismissCallback: null

    // "clipboardwipe" is this task's only consumer today; the shape is
    // written generically (message + commandArgv) so a future destructive
    // action can reuse this file the same way "theme"/"barorientation"
    // both reuse PickerMode.qml.
    required property string confirmId

    readonly property bool _isClipboardWipe: root.confirmId === "clipboardwipe"

    readonly property var _rows: ["Cancel", "Clear history", "Clear everything, including pins"]
    property int currentIndex: 0
    readonly property int count: root._rows.length

    readonly property string message: "Clearing history keeps your pins. Clearing everything removes both."

    function activate() {
        if (_isClipboardWipe && currentIndex > 0)
            Quickshell.execDetached([LauncherState.clipboardHelper, currentIndex === 1 ? "clear-history" : "clear-all"]);
        if (typeof dismissCallback === "function")
            dismissCallback();
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Design.spacingSm

        ShellText {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            text: root.message
            color: Colours.onSurfaceVariant
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            visible: root.message.length > 0
        }

        ListView {
            id: confirmListView
            width: parent.width
            height: 40 * root.count
            clip: true
            interactive: false
            model: root._rows
            currentIndex: root.currentIndex

            delegate: Rectangle {
                id: confirmDelegate
                required property string modelData
                required property int index

                width: confirmListView.width
                height: 40
                radius: 8
                color: root.currentIndex === confirmDelegate.index ? Colours.surfaceVariant : "transparent"

                ShellText {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                    text: confirmDelegate.modelData
                    color: confirmDelegate.index > 0 ? Colours.error : Colours.onSurface
                    font.pixelSize: 15
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.currentIndex = confirmDelegate.index;
                        root.activate();
                    }
                }
            }
        }
    }
}
