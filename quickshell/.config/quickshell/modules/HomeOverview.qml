import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "bar"
import "dashboard"

PanelWindow {
    id: overview
    signal dismissRequested()
    property Item paperButton: null
    property real homeAnchorX: width / 2
    function _beginDismiss() { card.dismiss(); }
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-desktop-switcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusiveZone: 0
    color: "transparent"

    readonly property var spaces: HomeComputer.destinations(screen)
    property int chosen: 0
    property int windowIndex: -1
    readonly property var windows: HomeComputer.windowsFor(chosen, screen)
    readonly property int tileCount: spaces.length
    readonly property int thumbnailCount: 0
    readonly property int thumbnailsWithContent: 0

    function renderedDestinations() {
        return spaces.map(space => space.title).join(",");
    }

    function seed() {
        if (spaces.some(space => space.number === chosen)) return;
        chosen = (spaces.find(space => space.selected) ?? spaces[0])?.number ?? 0;
        windowIndex = -1;
    }
    onSpacesChanged: seed()
    onWindowsChanged: if (windowIndex >= windows.length) windowIndex = -1

    function moveWorkspace(delta) {
        if (!spaces.length) return;
        const index = spaces.findIndex(space => space.number === chosen);
        const next = (index + spaces.length + delta) % spaces.length;
        chosen = spaces[next].number;
        windowIndex = -1;
        workspaceList.positionViewAtIndex(next, ListView.Contain);
    }

    function moveWindow(delta) {
        if (!windows.length) return;
        windowIndex = windowIndex < 0 ? (delta < 0 ? windows.length - 1 : 0)
            : (windowIndex + windows.length + delta) % windows.length;
        windowList.positionViewAtIndex(windowIndex, ListView.Contain);
    }

    function activate(number, window) {
        const output = screen;
        dismissRequested();
        Qt.callLater(() => {
            if (window) window.focus();
            else HomeComputer.activate(number, output);
        });
    }

    Rectangle {
        anchors.fill: parent
        color: AppearanceStyle.homeComputer ? "transparent" : "#38131d24"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: overview._beginDismiss()
        }
    }

    PaperScroll {
        id: card
        managed: true
        homeMotion: AppearanceStyle.homeComputer
        readonly property real shown: Motion.panelProgress(progress)
        opacity: homeMotion ? shown : 1
        onDismissed: overview.dismissRequested()
        width: Math.min(parent.width - 20, 744)
        readonly property int workspaceHeight: Math.min(6, Math.max(1, overview.spaces.length)) * 37
        readonly property int windowHeight: Math.min(7, Math.max(1, overview.windows.length)) * 39
        height: Math.min(parent.height - 20, width < 510 ? 108 + workspaceHeight + windowHeight
            : 79 + Math.max(workspaceHeight, windowHeight))
        x: overview.paperButton ? AppearanceStyle.paperPanelLeft(overview.paperButton, width, parent.width)
            : homeMotion ? HomeComputer.popoutLeft(overview.homeAnchorX, width, parent.width)
            : (parent.width - width) / 2
        y: overview.paperButton ? 0 : homeMotion ? parent.height - height - HomeComputer.popoutGap + Motion.panelOffset(shown, 1)
            : (parent.height - height) / 2

        Component.onCompleted: {
            overview.seed();
            forceActiveFocus();
        }
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Escape: overview._beginDismiss(); break;
            case Qt.Key_Tab:
            case Qt.Key_Backtab:
                if (event.modifiers & Qt.MetaModifier) overview._beginDismiss();
                else overview.moveWorkspace(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                break;
            case Qt.Key_Left: overview.moveWorkspace(-1); break;
            case Qt.Key_Right: overview.moveWorkspace(1); break;
            case Qt.Key_Up: overview.moveWindow(-1); break;
            case Qt.Key_Down: overview.moveWindow(1); break;
            case Qt.Key_Return:
            case Qt.Key_Enter: overview.activate(overview.chosen, overview.windows[overview.windowIndex]); break;
            default: return;
            }
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
        HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer }
        PaperFrame { anchors.fill: parent; visible: AppearanceStyle.paper }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 0

            PaperTitle {
                visible: AppearanceStyle.paper
                Layout.fillWidth: true
                title: "Workspaces"
                onCloseRequested: overview._beginDismiss()
            }
            HomeTitle {
                visible: AppearanceStyle.homeComputer
                title: "Workspace switcher"
                glyph: "filter_none"
                closable: true
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                onCloseRequested: overview._beginDismiss()
            }

            GridLayout {
                columns: card.width < 510 ? 1 : 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 8
                columnSpacing: 8
                rowSpacing: 6

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: card.width < 510
                    Layout.preferredWidth: card.width < 510 ? -1 : 224
                    Layout.fillHeight: true
                    ShellText {
                        text: "Workspaces"
                        color: Colours.onSurface
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                    ListView {
                        id: workspaceList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: card.width < 510 ? 94 : -1
                        model: overview.spaces
                        spacing: 3
                        clip: true

                        delegate: AtlasButton {
                            id: deskRow
                            required property var modelData
                            width: ListView.view.width
                            height: 34
                            text: modelData.title
                            readonly property bool ai: modelData.number === Compositor.aiWorkspaceNumber
                            Accessible.name: ai ? Compositor.aiWorkspaceLabel : "Workspace " + modelData.number + ", " + modelData.description
                            onClicked: {
                                if (overview.chosen === modelData.number) overview.activate(modelData.number);
                                else {
                                    overview.chosen = modelData.number;
                                    overview.windowIndex = -1;
                                }
                            }
                            checked: modelData.number === overview.chosen
                            background: Rectangle {
                                color: AppearanceStyle.paper ? (deskRow.checked ? Colours.primaryContainer : Colours.surfaceVariant) : "transparent"
                                border.width: AppearanceStyle.paper ? 1 : 0
                                border.color: Colours.outline
                                HomeBevel {
                                    anchors.fill: parent
                                    visible: AppearanceStyle.homeComputer
                                    face: deskRow.checked ? Colours.primaryContainer : Colours.surfaceVariant
                                    focused: deskRow.checked && overview.windowIndex < 0
                                    inset: deskRow.checked
                                }
                            }
                            contentItem: RowLayout {
                                spacing: 5
                                ShellText {
                                    visible: deskRow.ai
                                    text: Compositor.aiWorkspaceGlyph
                                    font.family: Design.symbolFontFamily
                                    font.pixelSize: 17
                                    color: caption.color
                                }
                                ShellText {
                                    id: caption
                                    Layout.fillWidth: true
                                    text: deskRow.text
                                    font: deskRow.font
                                    fontRole: deskRow.fontRole
                                    color: deskRow.checked ? Colours.onPrimaryContainer : Colours.onSurface
                                    horizontalAlignment: deskRow.ai ? Text.AlignLeft : Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ShellText {
                        text: "Open windows"
                        color: Colours.onSurface
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                    ShellText {
                        visible: !overview.windows.length
                        text: "This workspace is empty."
                        font.pixelSize: 14
                        color: Colours.onSurfaceVariant
                    }
                    ListView {
                        id: windowList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: overview.windows
                        clip: true
                        spacing: 3

                        delegate: AtlasButton {
                            id: windowRow
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            height: 36
                            Accessible.name: "Focus " + modelData.title
                            onClicked: overview.activate(overview.chosen, modelData)
                            checked: windowRow.index === overview.windowIndex
                            background: Rectangle {
                                color: AppearanceStyle.paper ? (windowRow.checked ? Colours.primaryContainer : Colours.surfaceVariant) : "transparent"
                                HomeBevel {
                                    anchors.fill: parent
                                    visible: AppearanceStyle.homeComputer
                                    face: windowRow.checked ? Colours.primaryContainer : Colours.surfaceVariant
                                    focused: windowRow.checked
                                }
                            }
                            contentItem: RowLayout {
                                spacing: 8
                                HomeIcon {
                                    visible: AppearanceStyle.homeComputer
                                    glyph: windowRow.modelData.entry ? HomeComputer.glyphFor(windowRow.modelData.entry) : "web_asset"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                }
                                ShellText {
                                    Layout.fillWidth: true
                                    text: windowRow.modelData.title
                                    font.pixelSize: 14
                                    elide: Text.ElideRight
                                    color: AppearanceStyle.paper && windowRow.checked ? Colours.onPrimaryContainer : Colours.onSurface
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
