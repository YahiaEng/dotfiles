import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"

PanelWindow {
    id: root
    required property var audio
    signal panelRequested(string name)
    signal settingsRequested()
    signal dismissRequested()
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "atlas-desktop-controls"
    MouseArea { anchors.fill: parent; onClicked: root.dismissRequested() }
    Rectangle {
        width: Math.min(340, parent.width - 16)
        height: contents.implicitHeight + 32
        anchors.right: parent.right
        anchors.top: BarStyle.mac ? parent.top : undefined
        anchors.bottom: BarStyle.windows ? parent.bottom : undefined
        anchors.margins: 8
        radius: BarStyle.mac ? 20 : 10
        color: Qt.alpha(Colours.surfaceContainerHigh, BarStyle.mac ? 0.94 : 0.99)
        border.color: Colours.outlineVariant
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: contents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            focus: true
            Component.onCompleted: forceActiveFocus()
            Keys.onEscapePressed: root.dismissRequested()
            spacing: 10
            ShellText {
                text: BarStyle.mac ? "Control Center" : "Quick Settings"
                heading: true
                color: Colours.onSurface
                font.pixelSize: 19
                font.weight: Font.DemiBold
            }
            GridLayout {
                columns: 2
                Layout.fillWidth: true
                Repeater {
                    model: [{title: "Wi-Fi", glyph: "wifi", panel: "wifi"}, {title: "Bluetooth", glyph: "bluetooth", panel: "bluetooth"},
                        {title: "Sound", glyph: "volume_up", panel: "audio"}, {title: "Settings", glyph: "settings", panel: ""}]
                    AtlasButton {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        id: control
                        text: modelData.title
                        background: Rectangle {
                            radius: BarStyle.mac ? 13 : 7
                            color: control.hovered || control.down ? Colours.primaryContainer : Colours.surfaceContainerHighest
                            border.width: control.visualFocus ? 2 : 1
                            border.color: control.visualFocus ? Colours.primary : Qt.alpha(Colours.onSurface, 0.15)
                        }
                        contentItem: Row {
                            spacing: 7
                            leftPadding: 6
                            ShellText {
                                anchors.verticalCenter: parent.verticalCenter
                                symbol: control.modelData.glyph
                                color: Colours.primary
                                font.pixelSize: 19
                            }
                            ShellText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: control.modelData.title
                                color: Colours.onSurface
                                font.pixelSize: 14
                            }
                        }
                        onClicked: modelData.panel ? root.panelRequested(modelData.panel) : root.settingsRequested()
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                AtlasButton {
                    text: root.audio.masterMuted ? "Unmute" : "Mute"
                    enabled: !!root.audio.defaultSink
                    onClicked: root.audio.setMasterMuted(!root.audio.masterMuted)
                }
                Slider {
                    id: volume
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    Accessible.name: "Output volume"
                    enabled: !!root.audio.defaultSink
                    value: root.audio.masterVolume
                    onMoved: root.audio.setMasterVolume(value)
                    background: Rectangle {
                        x: volume.leftPadding
                        y: (volume.height - height) / 2
                        width: volume.availableWidth
                        height: 4
                        radius: 2
                        color: Colours.outlineVariant
                        Rectangle {
                            width: parent.width * volume.visualPosition
                            height: parent.height
                            radius: parent.radius
                            color: Colours.primary
                        }
                    }
                    handle: Rectangle {
                        x: volume.leftPadding + volume.visualPosition * (volume.availableWidth - width)
                        y: (volume.height - height) / 2
                        width: BarStyle.mac ? 16 : 12
                        height: 16
                        radius: BarStyle.mac ? 8 : 3
                        color: Colours.primary
                        border.width: volume.visualFocus ? 2 : 0
                        border.color: Colours.onPrimary
                    }
                }
            }
        }
    }
}
