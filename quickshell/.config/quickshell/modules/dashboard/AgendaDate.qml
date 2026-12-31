import QtQuick
import QtQuick.Controls
import ".."

Item {
    id: cell
    property var scheme: Colours
    required property date date
    anchors.fill: parent
    readonly property string month: Qt.formatDate(date, "yyyy-MM")
    readonly property var events: Agenda.day(date)
    readonly property string source: Agenda.path
    onSourceChanged: Qt.callLater(() => Agenda.request(date))
    onMonthChanged: Qt.callLater(() => Agenda.request(date))
    Component.onCompleted: Agenda.request(date)
    Rectangle {
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 1; width: 4; height: 4; radius: 2
        visible: cell.events.length > 0; color: cell.scheme.tertiary
    }
    TapHandler {
        enabled: !!cell.source
        onTapped: {
            Agenda.request(cell.date);
            const popup = popupComponent.createObject(cell);
            popup.open();
        }
    }
    Component {
      id: popupComponent
      AtlasMenu {
        onClosed: destroy()
        id: agenda
        popupType: Popup.Window
        palette: AtlasPalette {}
        MenuItem { enabled: false; text: Qt.formatDate(cell.date, "dddd, d MMMM") }
        MenuItem {
            visible: !cell.events.length
            height: visible ? implicitHeight : 0
            enabled: false
            text: Agenda.months[cell.month]?.error || "No events"
        }
        Instantiator {
            model: cell.events
            MenuItem {
                required property var modelData
                text: (modelData.time || "All day") + "  " + modelData.title + (modelData.link ? "\nJoin meeting ↗" : "")
                onTriggered: if (modelData.link) Qt.openUrlExternally(modelData.link)
            }
            onObjectAdded: (index, item) => agenda.insertItem(index+2, item)
            onObjectRemoved: (index, item) => agenda.removeItem(item)
        }
    }
    }
}
