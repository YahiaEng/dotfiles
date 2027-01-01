import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"
import "questTerrain.js" as Terrain

PanelWindow {
    id: rail
    readonly property bool rpg: Prefs.getValue("bar.rpgBottomBar")
    readonly property string railDesign: Prefs.getValue("bar.questRailDesign")
    readonly property var metrics: AppearanceStyle.questRailMetrics(rpg)
    property bool animationAllowed: true
    readonly property rect controlRegion: Qt.rect(controls.x, controls.y, controls.width, controls.height)
    property bool appsOpen: false
    property bool dashboardOpen: false
    signal appsRequested()
    signal dashboardRequested()
    anchors { left: true; right: true; bottom: true }
    implicitHeight: metrics.height
    exclusiveZone: metrics.reserved
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "atlas-quest-edge-rail"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        item: controls
        Region { item: world.item?.hitTarget(0) ?? null }
        Region { item: world.item?.hitTarget(1) ?? null }
        Region { item: world.item?.hitTarget(2) ?? null }
        Region { item: world.item?.hitTarget(3) ?? null }
    }

    readonly property int shoulderPadding: rpg ? 58 : 33
    readonly property real shoulderLeft: Math.max(0, Math.floor(controls.x) - shoulderPadding)
    readonly property real shoulderRight: Math.min(width, Math.ceil(controls.x + controls.width) + shoulderPadding)
    readonly property int railTop: height - metrics.reserved
    readonly property int dockTop: metrics.crest

    readonly property real shoulderStep: Math.min(7, shoulderLeft / 5, (width - shoulderRight) / 5,
        (shoulderRight - shoulderLeft) / 10)
    readonly property string crest: {
        const left = shoulderLeft, right = shoulderRight, step = shoulderStep;
        const rise = (railTop - dockTop) / 4;
        return "M 0 " + railTop + " H " + left
            + " h " + step + " v " + -rise
            + " h " + step + " v " + -rise
            + " h " + step + " v " + -rise
            + " h " + step + " V " + dockTop
            + " H " + (right - 4 * step)
            + " V " + (dockTop + rise) + " h " + step
            + " v " + rise + " h " + step
            + " v " + rise + " h " + step
            + " V " + railTop + " H " + width;
    }

    Shape {
        visible: !rail.rpg
        anchors.fill: parent

        ShapePath {
            fillColor: AppearanceStyle.questFace(AppearanceStyle.questCase, AppearanceStyle.questWell, 0.33)
            strokeWidth: -1
            PathSvg { path: rail.crest + " V " + rail.height + " H 0 Z" }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: AppearanceStyle.questBronze
            strokeWidth: 1
            PathSvg { path: rail.crest }
        }
    }

    Rectangle {
        visible: !rail.rpg
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 3
        color: AppearanceStyle.questWell
    }

    Row {
        visible: !rail.rpg
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        Repeater {
            model: Math.ceil(rail.width / 24)
            Item {
                required property int index
                readonly property real tick: (rail.width - Math.ceil(rail.width / 24) * width) / 2
                    + index * width + width / 2
                width: 24
                height: 6
                Rectangle {
                    visible: parent.tick < rail.shoulderLeft || parent.tick > rail.shoulderRight
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 1
                    height: parent.height
                    color: AppearanceStyle.questSeam
                }
            }
        }
    }

    LazyLoader {
        active: rail.rpg && rail.visible
        PanelWindow {
            screen: rail.screen
            anchors { left: true; right: true; bottom: true }
            implicitHeight: rail.metrics.height
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "atlas-quest-scenery"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            Canvas {
                anchors.fill: parent
                readonly property real leftShoulder: rail.shoulderLeft
                readonly property real rightShoulder: rail.shoulderRight
                readonly property string railDesign: rail.railDesign
                onPaint: Terrain.draw(getContext("2d"), width, height, leftShoulder, rightShoulder,
                    railDesign, rail.metrics.crest)
                onAvailableChanged: if (available) requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onLeftShoulderChanged: requestPaint()
                onRightShoulderChanged: requestPaint()
                onRailDesignChanged: requestPaint()
            }
        }
    }

    Loader {
        id: world
        anchors.fill: parent
        active: rail.rpg
        sourceComponent: QuestRailWorld {
            shoulderLeft: rail.shoulderLeft
            shoulderRight: rail.shoulderRight
            railDesign: rail.railDesign
            controls: rail.controlRegion
            animate: Prefs.getValue("bar.animateBottomBar")
            running: rail.visible && rail.animationAllowed && Motion.motionEnabled
        }
    }

    Row {
        id: controls
        anchors.horizontalCenter: parent.horizontalCenter
        y: rail.rpg ? Math.floor((parent.height - height) / 2) : parent.height - (height + 7)
        spacing: 0
        Gate {
            text: "Apps"
            glyph: "apps"
            active: rail.appsOpen
            onClicked: rail.appsRequested()
        }
        Rectangle {
            width: 1
            height: controls.height - 12
            anchors.verticalCenter: parent.verticalCenter
            color: AppearanceStyle.questSeam
        }
        Gate {
            text: "Dashboard"
            glyph: "quest_journal"
            active: rail.dashboardOpen
            onClicked: rail.dashboardRequested()
        }
    }

    component Gate: AbstractButton {
        id: gate
        required property string glyph
        required property bool active
        readonly property bool highlighted: active || hovered || down || visualFocus
        implicitWidth: content.implicitWidth + 24
        implicitHeight: AppearanceStyle.questRailButtonHeight
        background: Rectangle {
            color: !gate.highlighted ? "transparent"
                : rail.rpg ? Qt.alpha(BarRoles.accent, gate.down ? 0.27 : 0.14)
                : AppearanceStyle.questFace(AppearanceStyle.questWell, BarRoles.accent, gate.down ? 0.31 : 0.21)
            border.width: gate.visualFocus ? 1 : 0
            border.color: BarRoles.accent
            Rectangle {
                visible: gate.highlighted
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.margins: 5
                anchors.bottomMargin: 2
                height: 1
                color: BarRoles.accent
            }
        }
        contentItem: Item {
            Row {
                id: content
                anchors.centerIn: parent
                spacing: 5
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    symbol: gate.glyph
                    font.pixelSize: 22
                    color: rail.rpg ? "#bdd194" : gate.highlighted ? BarRoles.accent : BarRoles.secondaryAccent
                }
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: gate.text
                    font.pixelSize: Design.fontBody
                    color: rail.rpg ? "#fff1d8" : gate.hovered ? BarRoles.onAccentContainer : BarRoles.ink
                }
            }
        }
    }
}
