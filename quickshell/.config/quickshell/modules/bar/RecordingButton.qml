import QtQuick
import ".."
import "../dashboard"

AtlasButton {
    visible: RecorderState.active
    width: 30; height: 30
    Accessible.name: "Stop recording"
    onClicked: RecorderState.stop()
    background: Rectangle { radius: AppearanceStyle.controlRadius(8); color: BarRoles.dangerContainer }
    contentItem: ShellText {
        text: "stop_circle"; font.family: Design.symbolFontFamily; font.pixelSize: 19
        color: BarRoles.onDangerContainer
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    }
}
