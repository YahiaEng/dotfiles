import QtQuick
import Quickshell
import "dashboard"

Item {
    id: bar
    required property var targetWindow
    property string title: targetWindow?.title ?? ""
    property string artwork: "apps"
    property bool minimized: false
    signal closeRequested()
    Component.onCompleted: MacWindows.bars = MacWindows.bars.concat([bar])
    Component.onDestruction: MacWindows.bars = MacWindows.bars.filter(item => item && item !== bar)
    Connections {
        target: AppearanceStyle
        function onMacChanged() { if (!AppearanceStyle.mac) bar.minimized = false; }
    }
    visible: AppearanceStyle.mac
    height: visible ? 44 : 0
    anchors { top: parent.top; left: parent.left; right: parent.right }

    function zoom(maximize) {
        if (maximize && !targetWindow.fullscreen)
            targetWindow.maximized = !targetWindow.maximized;
        else
            targetWindow.fullscreen = !targetWindow.fullscreen;
    }

    Rectangle {
        anchors.fill: parent
        color: Colours.surfaceContainer
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Colours.outlineVariant
        }
    }
    Item {
        anchors.fill: parent
        DragHandler {
            target: null
            onActiveChanged: if (active) bar.targetWindow.startSystemMove()
        }
        TapHandler {
            onDoubleTapped: bar.zoom(true)
        }
    }
    ShellText {
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 180)
        horizontalAlignment: Text.AlignHCenter
        text: bar.title
        fontRole: "heading"
        font.weight: Font.DemiBold
        font.pixelSize: 15
        color: Colours.onSurface
        elide: Text.ElideRight
    }
    Row {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        HoverHandler { id: cluster; blocking: false }
        Repeater {
            model: bar.visible ? [
                ["Close", "close", Colours.macClose],
                ["Minimize", "remove", Colours.macMinimize],
                [bar.targetWindow?.fullscreen ? "Exit full screen" : "Full screen",
                    bar.targetWindow?.fullscreen ? "close_fullscreen" : "open_in_full", Colours.macZoom]
            ] : []
            AtlasButton {
                id: light
                required property var modelData
                required property int index
                width: 22; height: 30
                padding: 0
                // A pointer press must not take focus from the restored page.
                // Qt can otherwise cancel the first click after remapping.
                focusPolicy: Qt.TabFocus
                Accessible.name: modelData[0] + " " + bar.title
                background: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14; height: 14; radius: 7
                        color: light.down ? Qt.darker(light.modelData[2], 1.15) : light.modelData[2]
                        border.color: Qt.alpha(Colours.shadeBlack, 0.13)
                    }
                }
                contentItem: ShellText {
                    visible: cluster.hovered || light.visualFocus
                    symbol: light.modelData[1]
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 11
                    color: Qt.alpha(Colours.shadeBlack, 0.78)
                }
                onClicked: {
                    if (index === 0) bar.closeRequested();
                    else if (index === 1) Qt.callLater(() => { bar.minimized = true; });
                    else bar.zoom(false);
                }
            }
        }
    }
}
