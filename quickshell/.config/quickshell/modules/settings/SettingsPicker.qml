import QtQuick
import QtQuick.Controls
import "../"
import "../dashboard"

AtlasMenu {
    id: picker
    required property var choices
    required property var current
    signal chosen(var value)

    margins: 8
    padding: 5
    y: parent.height + 4
    background: Rectangle {
        radius: AppearanceStyle.controlRadius(10)
        color: Colours.surfaceVariant
        border.width: 1
        border.color: Colours.outline
    }
    Repeater {
        model: picker.choices
        MenuItem {
            id: option
            required property var modelData
            text: modelData.display
            checked: picker.current === modelData.value
            indicator: null
            implicitHeight: 38
            onTriggered: picker.chosen(modelData.value)
            contentItem: ShellText {
                text: option.text
                color: option.highlighted ? Colours.onSecondaryContainer : option.checked ? SettingsInk.selectedText : Colours.onSurface
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            background: Rectangle {
                radius: AppearanceStyle.controlRadius(6)
                color: option.highlighted ? Colours.secondaryContainer
                     : option.checked ? SettingsInk.selection : "transparent"
            }
        }
    }
}
