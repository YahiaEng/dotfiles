import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"
import "../notifications"

PanelWindow {
    id: calendar
    property Item paperButton: null
    required property date today
    property date monthStart: new Date(today.getFullYear(), today.getMonth(), 1)
    signal notificationsRequested()
    signal dismissRequested()
    function close() { calendarSheet.dismiss(); }
    property real homeAnchorX: screen?.width ?? 0
    anchors {
        top: AppearanceStyle.paper
        bottom: !AppearanceStyle.paper
        right: !calendar.paperButton && !AppearanceStyle.homeComputer
        left: !!calendar.paperButton || AppearanceStyle.homeComputer
    }
    margins.right: paperButton ? 0 : 8
    margins.left: AppearanceStyle.homeComputer ? HomeComputer.popoutLeft(homeAnchorX, implicitWidth, screen?.width ?? implicitWidth)
        : paperButton ? AppearanceStyle.paperPanelLeft(paperButton, implicitWidth, screen?.width ?? implicitWidth, true) : 0
    margins.top: AppearanceStyle.paper && !paperButton ? 8 : 0
    margins.bottom: AppearanceStyle.homeComputer ? HomeComputer.popoutGap : AppearanceStyle.paper ? 0 : BarStyle.bottomGap
    implicitWidth: Math.min(340, (screen?.width || 356) - 16)
    implicitHeight: Math.min(body.implicitHeight + 32, (screen?.height || 720) - BarStyle.barHeight - BarStyle.bottomGap - 8)
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "quickshell-taskbar-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"
    SurfaceFocusGrab {
        surface: calendar
        companion: calendar.paperButton?.paperBar ?? null
        requested: AppearanceStyle.paper
        onDismissed: calendar.close()
    }
    function stepMonth(delta) {
        monthStart = new Date(monthStart.getFullYear(), monthStart.getMonth() + delta, 1);
    }

    PaperScroll {
        id: calendarSheet
        anchors.fill: parent
        managed: true
        homeMotion: AppearanceStyle.homeComputer
        readonly property real shown: Motion.panelProgress(progress)
        opacity: homeMotion ? shown : 1
        transform: Translate { y: calendarSheet.homeMotion ? Motion.panelOffset(calendarSheet.shown, 1) : 0 }
        onDismissed: calendar.dismissRequested()

        Rectangle {
            id: plate
            anchors.fill: parent
            radius: AppearanceStyle.controlRadius(12)
            HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer; face: parent.color }
            PaperFrame { anchors.fill: parent; visible: AppearanceStyle.paper }
            PixelFrame { anchors.fill: parent; visible: AppearanceStyle.pixel }
            color: AppearanceStyle.paper ? "transparent" : Colours.surfaceContainerHigh
            border.width: AppearanceStyle.paper ? 0 : 1
            border.color: Qt.alpha(Colours.onSurface, 0.24)
            TapHandler {}
        }
        Flickable {
            id: viewport
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            Column {
                id: body
                width: viewport.width
                focus: true
                Component.onCompleted: forceActiveFocus()
                Keys.onEscapePressed: calendar.close()
                spacing: 8
                PaperTitle {
                    visible: AppearanceStyle.paper
                    width: parent.width
                    title: "Calendar"
                    onCloseRequested: calendar.close()
                }
                HomeTitle {
                    visible: AppearanceStyle.homeComputer
                    width: parent.width
                    height: implicitHeight
                    title: "Calendar"
                    glyph: "calendar_month"
                    closable: true
                    onCloseRequested: calendar.close()
                }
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
                    font.family: AppearanceStyle.bodyFamily
                    font.pixelSize: 12
                }
                MonthGrid {
                    id: grid
                    width: parent.width; height: 186
                    month: calendar.monthStart.getMonth(); year: calendar.monthStart.getFullYear()
                    spacing: 2
                    delegate: Item {
                        required property var model
                        AgendaDate { date: model.date; z: 2 }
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
                AgendaSetup {}
                Repeater {
                    model: NotifServer.history.slice(0, 3)
                    AtlasButton {
                        required property var modelData
                        width: body.width
                        text: modelData.appName + "  ·  " + modelData.summary
                        onClicked: calendar.notificationsRequested()
                    }
                }
                AtlasButton {
                    width: parent.width
                    text: "Open notifications"
                    onClicked: calendar.notificationsRequested()
                }
            }
        }
    }
}
