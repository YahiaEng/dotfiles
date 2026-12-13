import QtQuick
import QtQuick.Controls
import ".."
import "../dashboard"

AtlasButton {
    id: button
    visible: Privacy.captures.length > 0
    width: 30
    height: 30
    Accessible.name: "Active capture"
    onClicked: details.open()
    background: Rectangle { color: Colours.tertiaryContainer; radius: AppearanceStyle.controlRadius(width / 2) }
    contentItem: ShellText {
        text: Privacy.captures.some(row => row.kind === "Screen share") ? "screen_share" :
            Privacy.captures.some(row => row.kind !== "Microphone") ? "videocam" : "mic"
        font.family: Design.symbolFontFamily
        font.pixelSize: 17
        color: Colours.onTertiaryContainer
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    AtlasMenu {
        id: details
        popupType: Popup.Window
        width: 280
        x: button.width - width
        palette: AtlasPalette {}
        background: Rectangle {
            radius: AppearanceStyle.controlRadius(8)
            color: Colours.surfaceContainerHigh
            border.color: Colours.outlineVariant
        }
        Instantiator {
            model: Privacy.captures
            MenuItem {
                id: entry
                required property var modelData
                contentItem: ShellText {
                    text: entry.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: Colours.onSurface
                    font.pixelSize: 13
                }
                text: modelData.kind + " · " + (modelData.app || "Unknown application") +
                    "\n" + (modelData.device || "Device unavailable")
            }
            onObjectAdded: (index, item) => details.insertItem(index, item)
            onObjectRemoved: (index, item) => details.removeItem(item)
        }
    }
}
