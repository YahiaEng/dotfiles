import QtQuick
import Quickshell
import "../"
import "../dashboard"
import "../notifications"

SectionPopout {
    id: menu
    required property var owner
    readonly property bool spaces: sectionId === "workspaces"
    readonly property bool inbox: sectionId === "notifications"
    readonly property bool apps: sectionId === "launcher"
    popoutTitle: spaces ? "Workspaces" : owner.titles[sectionId] ?? ""
    popoutGlyph: spaces ? "grid_view" : owner.symbols[sectionId] ?? ""
    function iconSource(icon) {
        if (!icon || (!icon.includes("/") && !Quickshell.hasThemeIcon(icon))) return "";
        return Quickshell.iconPath(icon, "");
    }
    wayfindingLabel: spaces ? "Open overview" : inbox ? "Open inbox" : apps ? "All apps" : "Open dashboard"
    onWayfindingActivated: owner.action(spaces ? "overview" : inbox ? "notifications" : apps ? "launcher" : "dashboard")
    readonly property var rows: {
        if (spaces) return owner.numbers.concat([Compositor.aiWorkspaceNumber, "launcher", "controls"]);
        if (apps) return DesktopEntries.applications.values.filter(app => !app.noDisplay).sort((a,b) => a.name.localeCompare(b.name)).slice(0, 9);
        if (inbox) return NotifServer.history.slice(0, 4);
        const controls = ["dashboard","battery","audio","wifi","bluetooth","resources","media","tray","updates","ethernet",
                "notifications","settings","power"].filter(id => id === "dashboard" || owner.available.includes(id));
        if (owner.compactWorkspaces) controls.unshift("workspaces");
        return controls;
    }
    bodyState: rows.length ? "populated" : "empty"
    emptyStateText: "No notifications"
    Grid {
        id: grid
        width: parent.width
        spacing: 6
        columns: menu.inbox ? 1 : 3
        Repeater {
            model: menu.rows
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool selected: menu.spaces && modelData === menu.owner.active
                readonly property bool destination: menu.spaces && typeof modelData === "number"
                readonly property var ws: destination ? menu.owner.space(modelData) : null
                readonly property string away: menu.owner.remote(ws)
                readonly property color ink: selected ? Colours.onPrimary : Colours.onSurface
                width: Math.floor((grid.width - grid.spacing * (grid.columns-1)) / grid.columns)
                height: 60
                radius: 12
                color: selected ? Colours.primary : mouse.containsMouse ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
                border.width: away ? 1 : 0
                border.color: Colours.tertiary
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    Image {
                        id: artwork
                        width: 23; height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        sourceSize: Qt.size(32,32)
                        visible: source.toString().length > 0 && status !== Image.Error
                        source: menu.apps ? menu.iconSource(card.modelData.icon) : ""
                    }
                    ShellText {
                        visible: !artwork.visible
                        anchors.horizontalCenter: parent.horizontalCenter
                        symbol: card.destination ? card.away ? "monitor" : card.modelData === 10 ? Compositor.aiWorkspaceGlyph : menu.owner.app(card.ws).icon
                            : menu.apps ? "apps" : menu.inbox ? "notifications" : menu.owner.symbols[card.modelData] ?? ""
                        font.pixelSize: 19
                        color: card.selected ? card.ink : Colours.primary
                    }
                    ShellText {
                        width: card.width - 8
                        text: card.destination ? card.modelData === 10 ? "AI" : card.modelData + " · " + menu.owner.app(card.ws).name
                            : menu.apps ? card.modelData.name : menu.inbox ? card.modelData.appName + " · " + card.modelData.summary : menu.owner.titles[card.modelData] ?? ""
                        textFormat: Text.PlainText
                        horizontalAlignment: Text.AlignHCenter
                        color: card.ink
                        elide: Text.ElideRight
                        font.pixelSize: 13
                    }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (card.destination) menu.owner.activate(card.modelData);
                        else if (menu.apps) { AppLaunch.launchDesktop(card.modelData.id + ".desktop"); PopoutController.closeNow(); }
                        else menu.owner.action(menu.inbox ? "notifications" : card.modelData);
                    }
                }
            }
        }
    }
}
