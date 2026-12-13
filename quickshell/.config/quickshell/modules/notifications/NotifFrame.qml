import QtQuick
import "../"
import "../dashboard"
import "../bar"

Item {
    id: frame
    property color accent: AppearanceStyle.questAccent("notifications")
    readonly property bool glass: Prefs.getValue("appearance.windowMaterial") === "liquid-glass"
    PaperFrame {
        anchors.fill: parent
        visible: AppearanceStyle.paper
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: 2
            color: Colours.primary
        }
    }
    HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer }
    QuestFrame {
        anchors.fill: parent
        visible: AppearanceStyle.pixel
        surface: AppearanceStyle.questWell
        accent: frame.accent
        Rectangle {
            x: 16
            y: 3
            width: 32
            height: 2
            color: frame.accent
        }
    }
    BarPlate {
        anchors.fill: parent
        part: "end"
        visible: BarStyle.styled && !AppearanceStyle.pixel
        fill: frame.glass ? Qt.alpha(BarRoles.shapeSurface, .72) : BarRoles.shapeSurface
    }
    Rectangle {
        anchors.fill: parent
        visible: !AppearanceStyle.pixel && !AppearanceStyle.paper && !AppearanceStyle.homeComputer && !BarStyle.styled
        radius: AppearanceStyle.windows ? 6 : AppearanceStyle.mac ? 21 : Design.popoutCornerRadius
        color: AppearanceStyle.windows ? Colours.surfaceContainerHigh
            : BarStyle.bottomBar ? Qt.alpha(Colours.surface, frame.glass ? .85 : .97)
            : frame.glass ? Qt.alpha(BarRoles.shapeSurface, .72) : BarRoles.shapeSurface
        border.width: BarStyle.bottomBar ? 1 : 0
        border.color: Qt.alpha(Colours.onSurface, .32)
        GlassRim { anchors.fill: parent; visible: BarStyle.bottomBar && frame.glass; cornerRadius: parent.radius }
        Rectangle {
            anchors { top: parent.top; left: parent.left; margins: 7 }
            width: 30
            height: 2
            visible: AppearanceStyle.windows
            color: Colours.primary
        }
        GradientBorder {
            anchors.fill: parent
            visible: !BarStyle.bottomBar
            borderWidth: Design.notifRingStrokeWidth
            topLeftRadius: parent.radius
            topRightRadius: parent.radius
            bottomLeftRadius: parent.radius
            bottomRightRadius: parent.radius
        }
    }
}
