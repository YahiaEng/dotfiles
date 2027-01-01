import QtQuick
import Quickshell
import "../../"
import "../../dashboard"

Item {
    id: row
    required property string label
    property bool expanded: false
    readonly property bool focusable: true
    property bool rowFocused: false
    readonly property string material: Prefs.getValue("appearance.windowMaterial")
    readonly property var choices: [{ name: "Blur", value: "blur" }, { name: "Liquid Glass", value: "liquid-glass" }]
        .filter(option => !AppearanceStyle.manifest.materials || AppearanceStyle.manifest.materials.includes(option.value))
    readonly property string currentDisplay: choices.find(item => item.value === material)?.name ?? choices[0]?.name ?? ""
    readonly property bool stacked: expanded || width < 410
    function activated() {
        if (choices.length > 1)
            Prefs.setValue("appearance.windowMaterial", choices.find(item => item.value !== material).value)
    }
    width: parent.width
    height: expanded ? 122 : stacked ? 78 : 54
    RowSurface { anchors.fill: parent; focused: row.rowFocused }
    SettingsLabel {
        x: Design.spacingMd
        y: row.stacked ? 4 : (row.height - height) / 2
        width: row.stacked ? row.width - 2 * x : controls.x - x - 5
        text: row.label
        helpText: "Blur softens the background. Liquid Glass adds transparency and a highlighted rim."
    }
    Row {
        id: controls
        anchors { right: parent.right; rightMargin: Design.spacingMd; bottom: parent.bottom; bottomMargin: row.stacked ? 6 : 10 }
        spacing: 5
        width: row.stacked ? row.width - 2 * Design.spacingMd : Math.min(230, row.width * 0.52)
        Repeater {
            model: row.choices
            AtlasButton {
                id: option
                required property var modelData
                width: (controls.width - controls.spacing * (row.choices.length - 1)) / row.choices.length
                height: row.expanded ? 86 : 34
                checked: modelData.name === row.currentDisplay
                text: modelData.name
                Accessible.role: Accessible.RadioButton
                onClicked: Prefs.setValue("appearance.windowMaterial", modelData.value)
                contentItem: Item {
                    Image {
                        anchors { top: parent.top; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 23 }
                        visible: row.expanded
                        source: visible ? "file://" + Quickshell.env("HOME") + "/.local/state/theme/current.jpg" : ""
                        sourceSize.width: 380
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        clip: true
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.55
                            height: parent.height * 0.75
                            radius: AppearanceStyle.controlRadius(7)
                            color: Qt.alpha(Colours.surface, option.modelData.value === "blur" ? 0.85 : 0.34)
                            border.color: Qt.alpha(Colours.onSurface, option.modelData.value === "blur" ? 0.22 : 0.86)
                            GlassRim {
                                anchors.fill: parent
                                visible: option.modelData.value === "liquid-glass"
                                cornerRadius: parent.radius
                            }
                        }
                    }
                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: row.expanded ? parent.height - height : (parent.height - height) / 2
                        text: option.text
                        font.pixelSize: 13
                        font.weight: option.checked ? Font.Bold : Font.Normal
                        color: Colours.onSurface
                    }
                }
            }
        }
    }
}
