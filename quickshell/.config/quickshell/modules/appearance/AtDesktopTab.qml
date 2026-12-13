import QtQuick
import QtQuick.Layouts
import ".."
import "../dashboard"

Flickable {
    id: root
    clip: true
    contentHeight: body.implicitHeight
    ColumnLayout {
        id: body
        width: root.width
        spacing: Design.spacingSm
        ShellText { text: "Desktop themes"; color: Colours.onSurface; font.pixelSize: Design.fontHeading }
        Repeater {
            model: AppearanceStyle.catalog
            AtlasButton {
                required property var modelData
                text: modelData.name
                checked: AppearanceStyle.desktop === modelData.id
                enabled: !AppearanceStyle.busy
                onClicked: AppearanceStyle.apply("--desktop", modelData.id)
            }
        }
        AtlasButton {
            visible: !!AppearanceStyle.selection.previous
            text: "Restore previous appearance"
            onClicked: AppearanceStyle.apply("--restore")
        }
        ShellText {
            Layout.fillWidth: true
            color: AppearanceStyle.error ? Colours.error : Colours.onSurfaceVariant
            text: AppearanceStyle.busy ? "Applying appearance…" : AppearanceStyle.error
            wrapMode: Text.Wrap
        }
    }
}
