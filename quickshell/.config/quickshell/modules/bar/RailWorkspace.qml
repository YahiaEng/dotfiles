import QtQuick
import "../"
import "../dashboard"

Item {
    id: tile
    required property var owner
    required property var slot
    readonly property bool vertical: owner.vertical
    readonly property bool ai: slot.id === "ai"
    readonly property int number: ai ? Compositor.aiWorkspaceNumber : slot.number
    readonly property var space: owner.space(number)
    readonly property var app: owner.app(space)
    readonly property int count: owner.windows(space).length
    readonly property bool selected: owner.active === number
    readonly property string away: owner.remote(space)
    readonly property bool urgent: space?.urgent ?? space?.is_urgent ?? false
    readonly property bool spine: owner.spine
    readonly property bool marked: spine && selected
    readonly property bool consoleKey: owner.consoleBar
    readonly property bool tab: owner.folio && !ai
    readonly property bool picture: owner.mosaic && !ai
    readonly property bool label: !spine && !ai && !consoleKey && (tab || selected || picture) && (count > 0 || selected)
        && (vertical ? slot.size >= (tab ? 50 : 74) : slot.size >= 88)
    readonly property bool icon: !ai && !consoleKey && !picture && (count || away || selected)
        && (vertical ? slot.size >= 43 : slot.size >= 47)
    readonly property color ink: marked ? Qt.tint(owner.ink, Qt.alpha(Colours.primary, 0.80))
        : selected ? Colours.onPrimary : urgent ? Colours.error : owner.ink
    readonly property string description: (ai ? Compositor.aiWorkspaceLabel : "Workspace " + number + " · " + app.name)
        + (away ? " · " + away : "") + (count ? " · " + count + (count === 1 ? " window" : " windows") : "")
    x: vertical ? 0 : slot.at
    y: vertical ? slot.at : 0
    width: vertical ? owner.depth : slot.size
    height: vertical ? slot.size : owner.depth
    Accessible.role: Accessible.Button
    Accessible.name: description
    Accessible.checked: selected
    Accessible.onPressAction: owner.activate(number)

    Rectangle {
        visible: tile.spine && !tile.ai && tile.owner.length >= 520
        x: tile.vertical ? (parent.width - width) / 2 : parent.width
        y: tile.vertical ? parent.height : (parent.height - height) / 2
        width: tile.vertical ? 2 : 5
        height: tile.vertical ? 5 : 2
        radius: 1
        color: Qt.alpha(tile.owner.ink, 0.22)
    }
    Rectangle {
        id: face
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: tile.tab && tile.vertical && tile.selected ? (tile.owner.leftSide ? 3 : -3) : 0
        width: tile.vertical ? tile.tab ? parent.width - (tile.selected ? 6 : 0)
            : Math.min(tile.picture ? 50 : tile.consoleKey ? 42 : 40, parent.width - 6) : parent.width
        height: tile.vertical ? parent.height : tile.tab ? parent.height : Math.min(tile.consoleKey ? 32 : 36, parent.height - 8)
        radius: tile.tab ? 0 : tile.picture ? 8 : tile.consoleKey ? 5 : Math.min(width, height) / 2
        color: {
            if (tile.selected) return tile.spine ? tile.owner.paper : Colours.primary;
            if (area.containsMouse) return Qt.tint(tile.owner.paper, Qt.alpha(tile.owner.ink, 0.17));
            return tile.consoleKey || tile.picture ? Colours.surfaceContainerHigh : tile.owner.paper;
        }
        border.width: tile.consoleKey || (tile.urgent && !tile.selected) ? 1 : 0
        border.color: tile.urgent ? Colours.error : Qt.alpha(tile.ink, 0.25)

        Rectangle {
            visible: tile.tab
            width: tile.vertical ? parent.width : 1
            height: tile.vertical ? 1 : parent.height
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            color: Qt.alpha(tile.ink, 0.26)
        }
        Rectangle {
            visible: tile.consoleKey
            width: parent.width - 6; height: 3; radius: 1
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.alpha(Colours.shadeBlack, 0.32)
        }
        Rectangle {
            visible: tile.consoleKey && (tile.count || tile.selected || tile.ai)
            anchors.horizontalCenter: parent.horizontalCenter
            y: 3; width: 12; height: 2; radius: 1
            color: tile.selected ? tile.ink : Colours.tertiary
        }
        Grid {
            anchors.centerIn: parent
            columns: tile.vertical ? 1 : 4
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            spacing: tile.vertical ? 2 : 5
            Row {
                spacing: 3
                ShellText {
                    visible: !tile.ai
                    text: String(tile.number)
                    font {
                        pixelSize: tile.picture ? 14 : 16
                        weight: tile.selected ? Font.Bold : !tile.count ? Font.Medium
                            : tile.spine ? Font.DemiBold : Font.Bold
                    }
                    color: tile.ink
                    opacity: tile.count || tile.selected ? 1 : tile.spine ? 0.80 : 0.74
                    anchors.verticalCenter: parent.verticalCenter
                }
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: tile.ai || !tile.spine && tile.away && (tile.vertical ? face.width >= 32 : tile.slot.size >= 35)
                    symbol: tile.ai ? Compositor.aiWorkspaceGlyph : "monitor"
                    color: tile.spine ? Colours.primary : tile.selected || tile.owner.folio ? tile.ink
                        : tile.away ? Colours.tertiary : Colours.primary
                    font.pixelSize: tile.spine ? 20 : tile.ai ? 21 : 14
                }
            }
            ShellText {
                visible: tile.icon && (tile.spine || !tile.away) && !(tile.tab && tile.vertical)
                symbol: tile.away ? "monitor" : tile.app.icon
                font.pixelSize: 16
                color: {
                    if (!tile.spine) return tile.selected || tile.tab ? tile.ink : Colours.primary;
                    if (tile.away) return Colours.tertiary;
                    return tile.selected ? Colours.primary : Qt.alpha(tile.ink, 0.78);
                }
            }
            ShellText {
                visible: tile.label && (!tile.picture || !tile.vertical && tile.slot.size >= 98)
                text: tile.app.name
                width: Math.min(implicitWidth, tile.vertical ? face.width - 2 : tile.picture ? 33 : tile.slot.size - 54)
                elide: Text.ElideRight
                font { pixelSize: 12; weight: Font.DemiBold }
                color: tile.ink
            }
            ShellText {
                visible: tile.tab && !tile.vertical && tile.slot.size >= 106 && tile.count && !tile.away
                text: String(tile.count)
                font.pixelSize: 12
                color: tile.ink
            }
            Item {
                visible: tile.picture && (tile.vertical ? tile.slot.size >= 45 : tile.slot.size >= 48)
                width: tile.vertical ? 36 : Math.min(36, tile.slot.size - (tile.label ? 66 : 30))
                height: tile.vertical ? Math.min(29, tile.slot.size - 24) : 24
                Repeater {
                    model: tile.picture ? Math.min(tile.count, 3) : 0
                    Rectangle {
                        required property int index
                        x: index ? Math.ceil(parent.width * 0.55) : 0
                        y: index === 2 ? Math.ceil(parent.height / 2) + 1 : 0
                        width: index ? parent.width - x : tile.count > 1 ? Math.floor(parent.width / 2) : parent.width
                        height: index && tile.count > 2 ? Math.floor(parent.height / 2) - 1 : parent.height
                        radius: 3
                        color: Qt.alpha(tile.ink, 0.15)
                        border.color: Qt.alpha(tile.ink, 0.68)
                    }
                }
                ShellText {
                    visible: !tile.count || parent.width >= 24
                    anchors.verticalCenter: parent.verticalCenter
                    x: tile.count > 1 ? 1 : (parent.width-width)/2
                    symbol: tile.app.icon
                    color: tile.ink
                    font.pixelSize: tile.count > 1 ? 12 : 15
                }
            }
        }
        Rectangle {
            visible: tile.away && (tile.ai || !tile.spine && !tile.vertical && tile.slot.size < 35)
            anchors.right: parent.right
            y: 3; width: 6; height: width; radius: width/2
            color: Colours.tertiary
        }
    }
    Rectangle {
        visible: tile.spine && !tile.ai && !tile.selected && !tile.icon && (tile.count || tile.away)
        width: 4; height: 4; radius: 2
        x: tile.vertical ? parent.width / 2 + 11 : (parent.width - width) / 2
        y: tile.vertical ? (parent.height - height) / 2 : parent.height / 2 + 11
        color: tile.away ? Colours.tertiary : Qt.alpha(tile.ink, 0.65)
    }
    // Keep the marker against the workspace-facing edge on both side bars.
    Rectangle {
        visible: tile.marked
        width: tile.vertical ? 2 : Math.max(0, Math.min(24, parent.width - 10))
        height: tile.vertical ? 24 : 2
        x: tile.vertical ? (tile.owner.leftSide ? parent.width - 5 : 3) : (parent.width - width) / 2
        y: tile.vertical ? (parent.height - height) / 2 : parent.height - 6
        radius: 1
        color: Colours.primary
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.owner.activate(tile.number)
        onWheel: event => {
            const ids = tile.owner.numbers.concat([Compositor.aiWorkspaceNumber]);
            const i = ids.indexOf(tile.owner.active);
            if (event.angleDelta.y) tile.owner.activate(ids[(i + ids.length - Math.sign(event.angleDelta.y)) % ids.length]);
        }
    }
    BarTooltipHost {
        anchorItem: tile
        active: area.containsMouse && !PopoutController.anyOpen
        text: tile.description
        tipId: "workspace"
        bottomBar: tile.owner.host.bottom
    }
}
