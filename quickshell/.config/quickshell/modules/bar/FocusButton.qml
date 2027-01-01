import QtQuick
import QtQuick.Controls
import ".."
import "../dashboard"

AtlasButton {
    id: button
    property bool compact: false
    visible: FocusSession.active
    width: compact ? 36 : Math.max(48, label.implicitWidth + 12)
    height: 30
    Accessible.name: (FocusSession.paused ? "Focus paused · " : "Focus · ") + FocusSession.display
    background: Rectangle { radius: AppearanceStyle.controlRadius(8); color: BarRoles.secondaryContainer }
    contentItem: ShellText {
        id: label
        anchors.centerIn: parent
        text: FocusSession.display
        color: BarRoles.onSecondaryContainer
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: button.compact ? 10 : 13
    }
    onClicked: menu.open()
    AtlasMenu {
        id: menu
        popupType: Popup.Window
        palette: AtlasPalette {}
        MenuItem { text: FocusSession.paused ? "Resume focus" : "Pause focus"; onTriggered: FocusSession.togglePause() }
        MenuItem {
            text: "Silence notifications"
            checkable: true
            checked: Prefs.getValue("focus.quiet")
            onTriggered: Prefs.setValue("focus.quiet", !Prefs.getValue("focus.quiet"))
        }
        MenuItem { text: "End focus session"; onTriggered: FocusSession.finish() }
    }
}
