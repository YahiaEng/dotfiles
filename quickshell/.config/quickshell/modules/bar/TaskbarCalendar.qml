import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"

PanelWindow {
    id: calendar
    required property date today
    property date monthStart: new Date(today.getFullYear(), today.getMonth(), 1)
    signal notificationsRequested()
    signal dismissRequested()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "quickshell-taskbar-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"
    function stepMonth(delta) {
        monthStart = new Date(monthStart.getFullYear(), monthStart.getMonth() + delta, 1);
    }

    MouseArea { anchors.fill: parent; onClicked: calendar.dismissRequested() }
    Rectangle {
        id: plate
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 8; bottomMargin: BarStyle.bottomGap }
        width: Math.min(340, parent.width - 16)
        height: body.implicitHeight + 32
        radius: 12
        color: Colours.surfaceContainerHigh
        border.color: Qt.alpha(Colours.onSurface, 0.24)
        TapHandler {}
    }
    Column {
        id: body
        parent: plate
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: calendar.dismissRequested()
        spacing: 8
        ShellText {
            text: Qt.formatDate(calendar.today, "dddd, d MMMM")
            font.pixelSize: 18; font.weight: Font.DemiBold; color: Colours.onSurface
        }
        Item {
            width: parent.width; height: 32
            ShellText {
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(calendar.monthStart, "MMMM yyyy")
                color: Colours.onSurface; font.pixelSize: 14
            }
            Row {
                anchors.right: parent.right
                AtlasButton { text: "‹"; Accessible.name: "Previous month"; onClicked: calendar.stepMonth(-1) }
                AtlasButton { text: "›"; Accessible.name: "Next month"; onClicked: calendar.stepMonth(1) }
            }
        }
        DayOfWeekRow {
            width: parent.width; height: 24
            palette: AtlasPalette {}
            font.pixelSize: 12
        }
        MonthGrid {
            id: grid
            width: parent.width; height: 186
            month: calendar.monthStart.getMonth(); year: calendar.monthStart.getFullYear()
            spacing: 2
            delegate: Item {
                required property var model
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height); height: width; radius: width / 2
                    visible: model.today
                    color: Colours.primary
                }
                ShellText {
                    anchors.centerIn: parent; text: model.day
                    color: model.today ? Colours.onPrimary : model.month === grid.month ? Colours.onSurface : Colours.onSurfaceVariant
                    opacity: model.month === grid.month ? 1 : 0.65
                }
            }
        }
        AtlasButton {
            width: parent.width
            text: "Open notifications"
            onClicked: { calendar.notificationsRequested(); calendar.dismissRequested(); }
        }
    }
}
