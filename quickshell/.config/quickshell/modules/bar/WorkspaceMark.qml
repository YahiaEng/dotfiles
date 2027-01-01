import QtQuick
import "../"
import "../dashboard"

Item {
    id: root

    required property int number
    required property bool focused
    required property bool occupied
    required property bool urgent
    required property bool vertical

    readonly property bool ai: number === Compositor.aiWorkspaceNumber
    readonly property string shape: BarStyle.shape
    readonly property bool numbered: shape === "bevel" || shape === "notch" || shape === "spine" || shape === "stepped"
    readonly property color ink: urgent ? BarRoles.danger : BarRoles.shapeAccent
    readonly property color quiet: urgent ? BarRoles.danger : BarRoles.shapeQuiet
    readonly property color stroke: focused ? ink : quiet

    width: AppearanceStyle.pixel ? 36 : vertical ? Design.barSlotHeight : Design.barSlotHeight + Design.spacingXs
    height: AppearanceStyle.pixel ? 36 : Design.barSlotHeight

    Rectangle {
        anchors.fill: parent
        visible: root.shape === "stepped"
        color: root.focused ? root.ink : AppearanceStyle.questFace(BarRoles.surfaceColour, "#102023", 0.38)
        border.width: 1
        border.color: root.focused ? BarRoles.accent : BarRoles.outlineColour
        Rectangle {
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 1 }
            height: 3
            color: AppearanceStyle.questFace(parent.color, "#000000", 0.33)
        }
    }

    Loader {
        anchors.fill: parent
        active: root.shape === "bevel" || root.shape === "notch"
        sourceComponent: BarPlate {
            vertical: root.vertical && root.shape === "notch"
            corners: root.shape === "bevel" ? [0, -5, 0, -5] : [0, 0, -5, -5]
            fill: root.focused ? root.ink : BarRoles.shapeRaised
            rim: root.stroke
        }
    }

    Rectangle {
        visible: root.occupied && !root.focused && root.shape === "bevel"
        width: 4
        height: width
        x: 2
        y: 2
        rotation: 45
        color: root.ink
    }

    Rectangle {
        visible: root.occupied && !root.focused && root.shape === "notch"
        width: root.vertical ? 1 : parent.width / 2
        height: root.vertical ? parent.height / 2 : 1
        x: root.vertical ? 3 : (parent.width - width) / 2
        y: root.vertical ? (parent.height - height) / 2 : parent.height - 4
        color: root.ink
    }

    Rectangle {
        anchors.centerIn: parent
        visible: !root.ai && root.shape === "orbit"
        width: root.focused ? 18 : (root.occupied ? 9 : 12)
        height: width
        radius: width / 2
        color: root.occupied && !root.focused ? root.ink : "transparent"
        border.width: root.occupied && !root.focused ? 0 : (root.focused ? 2 : 1)
        border.color: root.stroke

        Rectangle {
            anchors.centerIn: parent
            visible: root.focused
            width: 7
            height: width
            radius: width / 2
            color: root.ink
        }
    }

    Grid {
        anchors.centerIn: parent
        visible: !root.ai && root.shape === "split"
        columns: root.vertical ? 1 : 2
        spacing: 3

        Repeater {
            model: root.shape === "split" ? 2 : 0
            delegate: Rectangle {
                required property int index
                readonly property bool lit: root.focused || (index === 0 && root.occupied)
                width: root.vertical ? 14 : 7
                height: root.vertical ? 7 : 14
                radius: 2
                color: lit ? root.ink : "transparent"
                border.width: 1
                border.color: lit ? root.ink : root.quiet
            }
        }
    }

    Rectangle {
        visible: root.shape === "spine"
        x: root.vertical ? 1 : 0
        y: root.vertical ? 0 : parent.height - 2
        width: root.vertical ? 1 : root.width
        height: root.vertical ? root.height : 1
        color: BarRoles.shapeQuiet
    }

    Rectangle {
        visible: root.shape === "spine"
        readonly property int length: root.focused ? 15 : (root.occupied ? 5 : 1)
        readonly property int depth: root.focused || root.occupied ? 4 : 3
        x: root.vertical ? 1 : (root.width - width) / 2
        y: root.vertical ? (root.height - height) / 2 : root.height - 1 - height
        width: root.vertical ? depth : length
        height: root.vertical ? length : depth
        color: root.stroke
    }

    ShellText {
        visible: root.numbered || root.ai
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.vertical && (root.shape === "spine" || root.shape === "notch") ? 2 : 0
        anchors.verticalCenterOffset: !root.vertical && root.shape === "spine" ? -3
            : (!root.vertical && root.shape === "notch" ? -2 : 0)
        symbol: root.ai ? Compositor.aiWorkspaceGlyph : ""
        text: symbol ? (pixelGlyph || symbol) : root.shape === "bevel" ? String(root.number).padStart(2, "0") : String(root.number)
        font.pixelSize: root.ai ? Design.barGlyphSize : Design.barBodySize
        font.weight: Design.weightBody
        color: root.focused && (root.shape === "bevel" || root.shape === "notch" || root.shape === "stepped")
            ? (root.urgent ? BarRoles.onDanger : BarRoles.onShapeAccent)
            : (root.urgent || root.focused ? root.ink : BarRoles.capsuleFg)
    }
}
