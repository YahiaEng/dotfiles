import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import ".."
import "../dashboard"

FocusScope {
    id: cabinet
    required property var output
    property bool opened: false
    signal dismissRequested()
    readonly property int number: HomeComputer.active(output)
    readonly property var pins: HomeComputer.pins(number)
    readonly property var windows: HomeComputer.windowsFor(number, output)
    property bool editing: false
    readonly property var candidates: {
        const query = filter.text.trim().toLowerCase();
        return query ? HomeComputer.applications.filter(app => app.name.toLowerCase().includes(query)).slice(0, 18) : pins;
    }
    onNumberChanged: { editing = false; filter.clear(); }
    implicitWidth: 494
    implicitHeight: shell.implicitHeight + 4

    HomeBevel { anchors.fill: parent }

    ColumnLayout {
        id: shell
        anchors.fill: parent
        anchors.margins: 2
        spacing: 0

        HomeTitle {
            title: "Program cabinet"
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            closable: cabinet.opened
            onCloseRequested: cabinet.dismissRequested()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 8
            spacing: 5
            Repeater {
                model: HomeComputer.groups
                delegate: AtlasButton {
                    required property var modelData
                    id: groupTab
                    text: modelData.name
                    Accessible.name: modelData.name + " workspace"
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: Math.max(64, implicitWidth)
                    Layout.maximumWidth: cabinet.width < 350 ? 67 : 94
                    checkable: true
                    checked: cabinet.number === modelData.number
                    onClicked: HomeComputer.activate(modelData.number, cabinet.output)
                    contentItem: RowLayout {
                        spacing: 4
                        HomeIcon {
                            glyph: groupTab.modelData.icon
                            Layout.preferredWidth: 17
                            Layout.preferredHeight: 17
                        }
                        ShellText {
                            Layout.fillWidth: true
                            text: groupTab.text
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Colours.onSurface
                            elide: Text.ElideRight
                        }
                    }
                }
            }
            ShellText {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                visible: cabinet.number !== 1 && cabinet.number !== 2
                text: HomeComputer.label(cabinet.number)
                elide: Text.ElideRight
                color: Colours.onSurface
                font.pixelSize: 13
            }
            Item { Layout.fillWidth: true; visible: cabinet.number === 1 || cabinet.number === 2 }
            AtlasButton {
                text: cabinet.editing ? "Done" : "Edit pins"
                visible: cabinet.opened && cabinet.number > 0
                onClicked: {
                    cabinet.editing = !cabinet.editing;
                    if (cabinet.editing) filter.forceActiveFocus();
                    else filter.clear();
                }
            }
        }

        HomeBevel {
            Layout.fillWidth: true
            Layout.preferredHeight: cabinet.editing ? 138 : 94
            inset: true
            face: Colours.surfaceVariant
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 4

                AtlasTextField {
                    id: filter
                    Layout.fillWidth: true
                    visible: cabinet.editing
                    placeholderText: "Find apps to pin"
                    Accessible.name: placeholderText
                    selectByMouse: true
                    color: Colours.onSurface
                    background: HomeBevel {
                        inset: true
                        focused: filter.activeFocus
                        face: Colours.surface
                    }
                }

                ListView {
                    id: tools
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    orientation: ListView.Horizontal
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    spacing: 5
                    readonly property int cellWidth: Math.min(118, Math.max(78, Math.floor((width - 10) / 3)))
                    model: cabinet.editing ? cabinet.candidates : cabinet.pins
                    WheelHandler {
                        onWheel: event => tools.contentX = Math.max(0, Math.min(tools.contentWidth - tools.width,
                            tools.contentX - (event.angleDelta.x || event.angleDelta.y) / 2))
                    }
                    ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: AtlasButton {
                        id: tile
                        required property var modelData
                        readonly property bool pinned: cabinet.pins.some(app => app.id === modelData.id)
                        readonly property var running: cabinet.windows.find(win => win.entry?.id === modelData.id)
                        width: tools.cellWidth
                        height: Math.max(1, tools.height - 8)
                        text: modelData.name
                        Accessible.name: cabinet.editing ? (pinned ? "Unpin " : "Pin ") + text
                            : (running ? "Focus " : "Launch ") + text
                        checkable: cabinet.editing
                        checked: cabinet.editing && pinned
                        onActiveFocusChanged: if (activeFocus) tools.positionViewAtIndex(index, ListView.Contain)
                        required property int index

                        contentItem: ColumnLayout {
                            spacing: 1
                            HomeIcon {
                                glyph: HomeComputer.glyphFor(tile.modelData)
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                            }
                            ShellText {
                                text: tile.text
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: Colours.onSurface
                            }
                        }
                        ThemedToolTip {
                            text: tile.Accessible.name
                            visible: tile.hovered
                            delay: 600
                        }
                        onClicked: {
                            if (cabinet.editing) {
                                HomeComputer.togglePin(cabinet.number, modelData);
                                return;
                            }
                            if (running) running.focus();
                            else AppLaunch.launchDesktop(modelData.id + ".desktop");
                            if (cabinet.opened) cabinet.dismissRequested();
                        }
                    }
                }
            }

            ShellText {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: cabinet.editing ? 20 : 0
                visible: tools.count === 0
                text: cabinet.editing ? (filter.text ? "No matching apps" : "Search to add an app") : "No pinned tools"
                color: Colours.onSurfaceVariant
                font.pixelSize: 13
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 8
            spacing: 7
            ShellText {
                text: "Running"
                color: Colours.onSurfaceVariant
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            ShellText {
                Layout.fillWidth: true
                visible: cabinet.windows.length === 0
                text: "No open windows"
                color: Colours.onSurfaceVariant
                font.pixelSize: 13
            }
            ListView {
                id: runningView
                Layout.fillWidth: true
                Layout.preferredHeight: 29
                visible: cabinet.windows.length > 0
                orientation: ListView.Horizontal
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                spacing: 4
                model: cabinet.windows
                WheelHandler {
                    onWheel: event => runningView.contentX = Math.max(0, Math.min(runningView.contentWidth - runningView.width,
                        runningView.contentX - (event.angleDelta.x || event.angleDelta.y) / 2))
                }
                delegate: AtlasButton {
                    id: runningButton
                    required property var modelData
                    required property int index
                    text: modelData.entry?.name || modelData.title
                    Accessible.name: "Focus " + modelData.title
                    width: Math.min(130, implicitWidth)
                    height: runningView.height
                    ThemedToolTip {
                        text: runningButton.modelData.title
                        visible: runningButton.hovered
                        delay: 600
                    }
                    onActiveFocusChanged: if (activeFocus) runningView.positionViewAtIndex(index, ListView.Contain)
                    onClicked: {
                        modelData.focus();
                        if (cabinet.opened) cabinet.dismissRequested();
                    }
                }
            }
        }
    }
}
