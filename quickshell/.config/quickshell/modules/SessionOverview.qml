import QtQuick
import Quickshell
import Quickshell.Wayland
import "bar"
import "dashboard"

// Mango tags and Niri/Umbriel dynamic workspaces come from the live IPC feed.
PanelWindow {
    id: panel
    signal dismissRequested()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: BarStyle.bottomBar ? "quickshell-desktop-switcher" : "quickshell-overview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: Qt.alpha(Colours.surface, 0.83)
    readonly property var spaces: {
        const output = screen?.name ?? "";
        if (Compositor.isUmbriel) return Compositor.barWorkspaces(output);
        const local = Compositor.workspacesFor(output);
        if (!Compositor.isNiri || local.some(ws => ws.name === "ai")) return local;
        return local.concat(Compositor.workspaces.filter(ws => ws.name === "ai"));
    }
    function renderedDestinations() {
        return Array.from({length: cards.count}, (_, i) => cards.itemAtIndex(i)?.destination ?? "").join(",");
    }
    readonly property int tileCount: spaces.length
    readonly property int thumbnailCount: spaces.reduce((n, ws) => n + apps(ws).length, 0)
    readonly property int thumbnailsWithContent: thumbnailCount
    readonly property bool softwareRendering: true
    property var selectedId: null
    readonly property int selection: Math.max(0, spaces.findIndex(ws => ws.id === selectedId))
    readonly property int columns: Math.max(1, Math.min(spaces.length, 4, Math.floor((width - 24) / 204)))
    function seed() {
        if (!spaces.some(ws => ws.id === selectedId))
            selectedId = (spaces.find(ws => ws.is_active) ?? spaces[0])?.id ?? null;
    }
    onSpacesChanged: seed()
    Component.onCompleted: seed()
    function apps(space) {
        return Compositor.windowsInWorkspace(space);
    }
    function activate(space) {
        if (!space) return;
        Compositor.focusWorkspace(space.id, space.output);
        dismissRequested();
    }
    function select(index) {
        index = Math.max(0, Math.min(spaces.length - 1, index));
        if (spaces[index]) {
            selectedId = spaces[index].id;
            cards.positionViewAtIndex(index, GridView.Contain);
        }
    }
    MouseArea { anchors.fill: parent; onClicked: panel.dismissRequested() }
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Tab:
                if (!(event.modifiers & Qt.MetaModifier)) return;
                panel.dismissRequested();
                break;
            case Qt.Key_Escape: panel.dismissRequested(); break;
            case Qt.Key_Return: case Qt.Key_Enter: panel.activate(panel.spaces[panel.selection]); break;
            case Qt.Key_Left: panel.select(panel.selection - 1); break;
            case Qt.Key_Right: panel.select(panel.selection + 1); break;
            case Qt.Key_Up: panel.select(panel.selection - panel.columns); break;
            case Qt.Key_Down: panel.select(panel.selection + panel.columns); break;
            default:
                if (event.key < Qt.Key_0 || event.key > Qt.Key_9) return;
                const number = event.key === Qt.Key_0 ? 10 : event.key - Qt.Key_0;
                const destinations = Compositor.isNiri ? Compositor.workspaces : panel.spaces;
                const target = destinations.find(ws => Compositor.workspaceNumber(ws) === number);
                const sixth = Compositor.isUmbriel && number === 6 ? panel.spaces[5] : null;
                panel.activate(target ?? (sixth?.name === "ai" ? sixth : null));
            }
            event.accepted = true;
        }
        Column {
            width: Math.min(parent.width - 32, panel.columns * (AppearanceStyle.pixel ? 350 : 320))
            height: implicitHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: BarStyle.windows ? Math.max(12, parent.height - height - 70)
                : BarStyle.mac ? Math.min(64, (parent.height - height) / 2) : (parent.height - height) / 2
            spacing: 12
            ShellText {
                id: heading
                x: 6
                text: "Workspaces"
                font.pixelSize: 25
                font.weight: Font.DemiBold
                color: Colours.onSurface
            }
            ShellText {
                visible: panel.tileCount === 0
                x: 6
                text: "Waiting for " + Compositor.sessionName + " workspaces…"
                color: Colours.onSurfaceVariant
            }
            GridView {
                id: cards
                width: parent.width
                height: Math.min(Math.ceil(panel.tileCount / panel.columns) * cellHeight,
                                 Math.max(96, panel.height - heading.height - 132))
                cellWidth: width / panel.columns
                cellHeight: Math.min(178, Math.max(120, panel.height / 4))
                clip: true
                model: panel.spaces
                delegate: Item {
                    id: tile
                    readonly property alias destination: workspaceName.text
                    required property var modelData
                    required property int index
                    readonly property var apps: panel.apps(modelData)
                    readonly property bool ai: Compositor.workspaceNumber(modelData) === Compositor.aiWorkspaceNumber
                    width: cards.cellWidth; height: cards.cellHeight
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 5
                        radius: AppearanceStyle.controlRadius(12)
                        color: Colours.surfaceContainerHigh
                        border.width: panel.selection === tile.index ? 2 : 1
                        border.color: panel.selection === tile.index ? Colours.primary : Colours.outlineVariant
                        Image {
                            anchors.fill: parent
                            anchors.margins: 7
                            source: "file://" + Quickshell.env("HOME") + "/.local/state/theme/current.jpg"
                            sourceSize.width: 480
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            opacity: tile.apps.length ? .32 : .16
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.activate(tile.modelData)
                        }
                        Row {
                            id: caption
                            x: 15; y: 13; spacing: 8
                            width: parent.width - 30
                            Rectangle {
                                visible: !tile.ai
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8; height: 8; radius: 4
                                color: tile.modelData.is_active ? Colours.primary : Colours.outlineVariant
                            }
                            ShellText {
                                visible: tile.ai
                                anchors.verticalCenter: parent.verticalCenter
                                symbol: Compositor.aiWorkspaceGlyph
                                text: pixelGlyph || symbol
                                fontRole: "icon"
                                font.pixelSize: 16
                                color: tile.modelData.is_active ? Colours.primary : Colours.onSurface
                            }
                            ShellText {
                                width: parent.width - (tile.ai ? 24 : 16); elide: Text.ElideRight
                                id: workspaceName
                                text: Compositor.workspaceLabel(tile.modelData)
                                font.pixelSize: 16; font.weight: Font.DemiBold; color: Colours.onSurface
                            }
                        }
                        ListView {
                            anchors { left: parent.left; right: parent.right; top: caption.bottom; bottom: parent.bottom; margins: 10 }
                            model: tile.apps; clip: true; spacing: 3
                            interactive: contentHeight > height
                            delegate: Rectangle {
                                id: app
                                required property var modelData
                                width: ListView.view.width; height: 38; radius: AppearanceStyle.controlRadius(7)
                                color: hover.hovered ? Colours.secondaryContainer : Colours.surfaceContainer
                                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                                readonly property string iconName: DesktopEntries.heuristicLookup(modelData.app_id)?.icon ?? ""
                                ShellText {
                                    anchors.centerIn: icon
                                    visible: !app.iconName || icon.status === Image.Error
                                    symbol: "web_asset"; font.pixelSize: 22; color: Colours.primary
                                }
                                Image {
                                    id: icon
                                    x: 7; anchors.verticalCenter: parent.verticalCenter
                                    width: 23; height: 23; sourceSize: Qt.size(32,32); asynchronous: true
                                    source: app.iconName ? Quickshell.iconPath(app.iconName, true) : ""
                                }
                                ShellText {
                                    anchors { left: icon.right; right: parent.right; verticalCenter: parent.verticalCenter; margins: 7 }
                                    text: app.modelData.title || app.modelData.app_id
                                    font.pixelSize: 14; elide: Text.ElideRight; color: Colours.onSurface
                                }
                                TapHandler { onTapped: { Compositor.focusWindow(app.modelData.id); panel.dismissRequested(); } }
                            }
                        }
                    }
                }
            }
        }
    }
}
