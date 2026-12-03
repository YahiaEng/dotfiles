import QtQuick
import Quickshell
import "../../"
import "../../dashboard"

Item {
    id: row
    required property string label
    readonly property bool focusable: true
    property bool rowFocused: false
    readonly property string material: Prefs.getValue("appearance.windowMaterial")
    function activated() { Prefs.setValue("appearance.windowMaterial", material === "blur" ? "liquid-glass" : "blur"); }
    width: parent.width
    height: 118

    ShellText {
        x: 4; text: row.label; font.pixelSize: 14; font.weight: Font.DemiBold; color: Colours.onSurface
    }
    Row {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; top: parent.top; topMargin: 24 }
        spacing: 8
        Repeater {
            model: [{ name: "Blur", value: "blur" }, { name: "Liquid Glass", value: "liquid-glass" }]
            Rectangle {
                id: card
                required property var modelData
                readonly property bool selected: row.material === modelData.value
                width: (row.width - 8) / 2; height: row.height - 24; radius: 9
                color: Colours.surfaceContainerHigh
                border.width: selected || row.rowFocused ? 2 : 1
                border.color: selected ? Colours.primary : Colours.outlineVariant
                Accessible.role: Accessible.RadioButton; Accessible.name: modelData.name; Accessible.checked: selected
                Accessible.onPressAction: Prefs.setValue("appearance.windowMaterial", modelData.value)
                Item {
                    anchors { fill: parent; margins: 4; bottomMargin: 27 }
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: "file://" + Quickshell.env("HOME") + "/.local/state/theme/current.jpg"
                        sourceSize.width: 380; fillMode: Image.PreserveAspectCrop; asynchronous: true
                    }
                    Rectangle {
                        anchors.centerIn: parent; width: parent.width * 0.52; height: parent.height * 0.73; radius: 7
                        color: Qt.alpha(Colours.surface, card.modelData.value === "blur" ? 0.83 : 0.34)
                        border.color: Qt.alpha(Colours.onSurface, card.modelData.value === "blur" ? 0.22 : 0.86)
                        GlassRim {
                            anchors.fill: parent
                            visible: card.modelData.value === "liquid-glass"
                            cornerRadius: parent.radius
                        }
                        Column {
                            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 5
                            Rectangle { width: 34; height: 4; radius: 2; color: Colours.onSurface }
                            Rectangle { width: 53; height: 2; radius: 1; color: Colours.onSurfaceVariant }
                        }
                    }
                }
                ShellText { x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; text: card.modelData.name; color: Colours.onSurface; font.pixelSize: 13 }
                ShellText { anchors { right: parent.right; bottom: parent.bottom; rightMargin: 9; bottomMargin: 4 } text: card.selected ? "check_circle" : "radio_button_unchecked"; font.family: Design.symbolFontFamily; font.pixelSize: 17; color: card.selected ? Colours.primary : Colours.onSurfaceVariant }
                TapHandler { onTapped: Prefs.setValue("appearance.windowMaterial", card.modelData.value) }
            }
        }
    }
}
