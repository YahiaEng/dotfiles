import QtQuick
import QtQuick.Controls
import "dashboard"

ToolButton {
    id: button
    property bool pixelStyle: AppearanceStyle.pixel
    property string activationSound: "click"
    property string fontRole: "body"
    onClicked: if (activationSound) InterfaceSounds.play(activationSound)
    palette: AtlasPalette {}
    horizontalPadding: 8
    verticalPadding: 4
    font.family: AppearanceStyle.familyFor(fontRole)
    contentItem: ShellText {
        symbol: button.font.family === Design.symbolFontFamily ? button.text : ""
        fontRole: symbol ? "icon" : button.fontRole
        text: pixelGlyph || button.text
        font: {
            if (!pixelGlyph) return button.font;
            const size = button.font.pixelSize > 0 ? { pixelSize: button.font.pixelSize }
                : { pointSize: button.font.pointSize };
            return Qt.font(Object.assign(size, { family: AppearanceStyle.pixelIconFamily }));
        }
        color: AppearanceStyle.paper
            ? button.down || button.visualFocus ? Colours.onPrimaryContainer : button.checked ? Colours.primary : Colours.onSurface
            : button.checked ? Colours.onPrimaryContainer : Colours.onSurface
        opacity: button.enabled ? 1 : 0.65
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        HomeBevel {
            anchors.fill: parent
            visible: AppearanceStyle.homeComputer
            face: parent.fill
            inset: button.down || button.checked
            focused: button.visualFocus
        }
        readonly property color fill: button.checked || button.down ? Colours.primaryContainer : button.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
        radius: AppearanceStyle.controlRadius(7)
        PixelFrame { anchors.fill: parent; visible: button.pixelStyle; stepSize: 2; surface: parent.fill; light: button.visualFocus ? Colours.primary : Colours.outline }
        color: AppearanceStyle.paper || button.pixelStyle ? "transparent" : fill
        border.width: button.visualFocus && !button.pixelStyle && !AppearanceStyle.paper ? 2 : 0
        Loader {
            anchors.fill: parent
            active: AppearanceStyle.paper && (button.down || button.visualFocus || button.hovered || button.checked)
            sourceComponent: PaperFrame {
                ticket: true
                face: button.down || button.visualFocus ? Colours.primaryContainer
                    : button.checked ? Colours.secondaryContainer : Colours.surfaceVariant
                edge: button.checked || button.visualFocus ? Colours.primary : Colours.outline
            }
        }
        Rectangle {
            visible: AppearanceStyle.paper && button.checked
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: 2
            color: Colours.primary
        }
        border.color: Colours.primary
    }
}
