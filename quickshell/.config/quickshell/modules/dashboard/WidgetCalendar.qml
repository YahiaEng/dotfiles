import QtQuick
import QtQuick.Controls
import Quickshell
import "../"

Column {
    id: calendar
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int offset: 0
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + offset, 1)
    Row {
        width: parent.width
        AtlasButton { text: "‹"; Accessible.name: "Previous month"; onClicked: calendar.offset-- }
        ShellText {
            width: parent.width - back.implicitWidth * 2
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(calendar.month, "MMM yyyy"); color: Colours.primary
        }
        AtlasButton { id: back; text: "›"; Accessible.name: "Next month"; onClicked: calendar.offset++ }
    }
    DayOfWeekRow { width: parent.width; height: 22; palette: AtlasPalette {}
        delegate: ShellText {
            required property var model
            text: model.shortName; font.pixelSize: 11; color: Colours.onSurfaceVariant
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        }
    }
    MonthGrid {
        id: days
        width: parent.width; height: 126
        month: calendar.month.getMonth(); year: calendar.month.getFullYear()
        delegate: Rectangle {
            required property var model
            AgendaDate { date: model.date; z: 2 }
            color: model.today ? Colours.primary : "transparent"; radius: 9
            ShellText {
                anchors.centerIn: parent; text: model.day; font.pixelSize: 12
                color: model.today ? Colours.onPrimary : Colours.onSurface
                opacity: model.month === days.month ? 1 : 0.45
            }
        }
    }
    AgendaSetup { anchors.horizontalCenter: parent.horizontalCenter }
}
