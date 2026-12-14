import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../dashboard"

PanelWindow {
    id: bar
    signal menuRequested(real anchorX)
    signal cabinetRequested(real anchorX)
    signal overviewRequested(real anchorX)
    signal calendarRequested(real anchorX)
    signal calendarDismissed()
    signal notificationsRequested(real anchorX)
    signal panelRequested(string panel, real anchorX)
    signal dismissRequested()
    property bool calendarOpen: false
    property real calendarAnchorX: width
    property bool cabinetOpen: false
    property bool muted: false
    property bool networkAvailable: true
    property bool bluetoothEnabled: false
    property bool dismissBehindPopout: false
    property bool dismissOnBar: false
    readonly property int workspace: HomeComputer.active(screen)
    readonly property bool compact: width < 880
    readonly property bool stacked: width < 510
    readonly property var destinations: HomeComputer.destinations(screen)
        .filter(slot => slot.number !== Compositor.aiWorkspaceNumber)
    onWorkspaceChanged: Qt.callLater(keepActiveInView)
    onDestinationsChanged: Qt.callLater(keepActiveInView)

    function revealWorkspace(button) {
        if (!button) return;
        if (button.x < workspaceList.contentX)
            workspaceList.contentX = button.x;
        else if (button.x + button.width > workspaceList.contentX + workspaceList.width)
            workspaceList.contentX = button.x + button.width - workspaceList.width;
    }

    function keepActiveInView() {
        revealWorkspace(workspaceButtons.itemAt(destinations.findIndex(slot => slot.number === workspace)));
    }

    anchors { left: true; right: true; bottom: true }
    implicitHeight: stacked ? 78 : BarStyle.barHeight
    exclusiveZone: implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "atlas-home-taskbar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    HomeBevel { anchors.fill: parent; face: Colours.surfaceVariant }
    MouseArea {
        anchors.fill: parent
        enabled: bar.dismissOnBar
        acceptedButtons: Qt.AllButtons
        onPressed: bar.dismissRequested()
    }
    LazyLoader {
        active: bar.dismissBehindPopout
        TaskbarDismissArea {
            screen: bar.screen
            barInset: bar.visible ? bar.implicitHeight : 0
            onDismissRequested: bar.dismissRequested()
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    LazyLoader {
        id: calendarPopup
        active: bar.visible && bar.calendarOpen
        TaskbarCalendar {
            screen: bar.screen
            homeAnchorX: bar.calendarAnchorX
            today: clock.date
            onDismissRequested: bar.calendarDismissed()
            onNotificationsRequested: bar.notificationsRequested(inboxControl.anchorX())
        }
    }

    component Control: AtlasButton {
        id: control
        property string glyph: ""
        property bool showText: !bar.compact
        function anchorX() { return mapToItem(null, width / 2, height / 2).x; }
        height: 32
        Layout.preferredWidth: showText && text ? label.implicitWidth + (glyph ? 37 : 20) : glyph ? 34 : label.implicitWidth + 12
        Layout.preferredHeight: height
        contentItem: RowLayout {
            spacing: 5
            HomeIcon {
                visible: !!control.glyph
                glyph: control.glyph
                Layout.preferredWidth: 17
                Layout.preferredHeight: 17
            }
            ShellText {
                id: label
                visible: control.showText || !control.glyph
                text: control.text
                color: Colours.onSurface
                fontRole: control.fontRole
                font.pixelSize: 15
                Layout.fillWidth: true
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 3
        RowLayout {
            spacing: bar.compact ? 3 : 5
            Control {
                text: "Menu"
                activationSound: ""
                glyph: "apps"
                Accessible.name: "Super menu"
                onClicked: bar.menuRequested(anchorX())
            }
            AiWorkspaceButton {
                output: bar.screen
                bottomBar: true
                Layout.preferredWidth: 34
                Layout.preferredHeight: 32
            }
            Item {
                id: workspaceSlot
                visible: !bar.stacked
                Layout.preferredWidth: Math.min(workspaceRow.implicitWidth,
                    Math.max(80, bar.width - (bar.compact ? 260 : 390)
                        - (powerControl.visible ? powerControl.Layout.preferredWidth : 0)))
                Layout.preferredHeight: 32
            }
            Control {
                text: "Overview"
                glyph: "filter_none"
                Accessible.name: "Workspace overview"
                onClicked: bar.overviewRequested(anchorX())
            }
            Control {
                text: "Cabinet"
                glyph: "folder"
                Accessible.name: "Program cabinet"
                checkable: true
                checked: bar.cabinetOpen
                onClicked: bar.cabinetRequested(anchorX())
            }
            Item { Layout.fillWidth: true }
            Control {
                id: inboxControl
                visible: bar.width >= 380
                glyph: "notifications"
                showText: false
                Accessible.name: "Notifications"
                onClicked: bar.notificationsRequested(anchorX())
            }
            Control {
                glyph: bar.networkAvailable ? "wifi" : "wifi_off"
                showText: false
                Accessible.name: "Network"
                onClicked: bar.panelRequested("wifi", anchorX())
            }
            Control {
                glyph: bar.muted ? "volume_off" : "volume_up"
                showText: false
                Accessible.name: "Audio"
                onClicked: bar.panelRequested("audio", anchorX())
            }
            Control {
                visible: bar.width >= 410
                glyph: bar.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled"
                showText: false
                Accessible.name: "Bluetooth"
                onClicked: bar.panelRequested("bluetooth", anchorX())
            }
            Control {
                id: powerControl
                visible: BarEntryModel.entryVisible("power")
                glyph: "power_settings_new"
                showText: false
                activationSound: ""
                Accessible.name: "Power Menu"
                onClicked: PopoutController.requestPowerMenu(bar.screen)
            }
            Control {
                text: Qt.formatTime(clock.date, "hh:mm")
                fontRole: "readout"
                glyph: bar.compact ? "" : "schedule"
                Accessible.name: "Calendar, " + text
                checkable: true
                checked: bar.calendarOpen
                onClicked: if (bar.calendarOpen) calendarPopup.item?.close()
                    else bar.calendarRequested(anchorX())
            }
        }
        Item {
            id: workspaceBand
            visible: bar.stacked
            Layout.fillWidth: true
            Layout.preferredHeight: 28
        }
    }

    Flickable {
        id: workspaceList
        parent: bar.stacked ? workspaceBand : workspaceSlot
        anchors.fill: parent
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        contentWidth: workspaceRow.implicitWidth
        onWidthChanged: Qt.callLater(bar.keepActiveInView)
        WheelHandler {
            onWheel: event => workspaceList.contentX = Math.max(0, Math.min(workspaceList.contentWidth - workspaceList.width,
                workspaceList.contentX - (event.angleDelta.x || event.angleDelta.y) / 2))
        }

        Row {
            id: workspaceRow
            height: workspaceList.height
            spacing: 3

            Repeater {
                id: workspaceButtons
                model: bar.destinations

                AtlasButton {
                    id: destination
                    required property var modelData
                    text: modelData.title
                    Accessible.name: modelData.description + (modelData.selected ? ", current workspace " : ", workspace ") + modelData.number
                    width: Math.min(bar.stacked ? 145 : 190, Math.max(60, caption.implicitWidth + 16))
                    height: workspaceRow.height
                    horizontalPadding: 6
                    hoverEnabled: true
                    background: HomeBevel {
                        face: destination.modelData.selected || destination.down ? Colours.primaryContainer
                            : destination.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
                        inset: destination.modelData.selected || destination.down
                        focused: destination.visualFocus
                    }
                    BarTooltipHost {
                        anchorItem: destination
                        bottomBar: true
                        tipId: "workspace-" + destination.modelData.number
                        active: destination.hovered
                        text: active ? HomeComputer.workspaceTooltip(destination.modelData.number, bar.screen) : ""
                        delay: 600
                    }
                    contentItem: ShellText {
                        id: caption
                        text: destination.text
                        color: destination.modelData.selected ? Colours.onPrimaryContainer : Colours.onSurface
                        font.pixelSize: 15
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    onActiveFocusChanged: if (activeFocus) bar.revealWorkspace(destination)
                    onClicked: HomeComputer.activate(modelData.number, bar.screen)
                }
            }
        }
    }
}
