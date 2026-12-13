import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import "../"

PanelWindow {
    id: root
    required property var audioBackend
    required property var wifiBackend
    signal dismissFinished()
    signal panelRequested(string name)

    readonly property bool wiredConnected: Networking.devices.values.some(device =>
        device.type === DeviceType.Wired && device.connected)
    readonly property bool wifiConnected: wifiBackend?.wifiDevice?.connected === true

    function requestDismiss() {
        dismissFinished();
    }

    anchors { top: true; right: true }
    margins.top: 76
    margins.right: 12
    implicitWidth: Math.min(385, (screen?.width ?? 410) - 24)
    implicitHeight: body.implicitHeight + 22
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-panel-quest-controls"
    WlrLayershell.keyboardFocus: Compositor.externalWorkspaces ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    color: "transparent"

    SurfaceFocusGrab {
        surface: root
        requested: root.visible
        onDismissed: root.requestDismiss()
    }

    QuestFrame {
        anchors.fill: parent
        accent: Colours.secondary
    }

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        spacing: 10
        focus: true
        Keys.onEscapePressed: root.requestDismiss()
        Component.onCompleted: forceActiveFocus()

        QuestTitleBar {
            Layout.fillWidth: true
            title: "Quick Settings"
            subtitle: "System controls"
            glyph: "tune"
            accent: Colours.secondary
            onCloseRequested: root.requestDismiss()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            NetworkTile {
                Layout.fillWidth: true
                glyph: root.wifiConnected ? "wifi" : "wifi_off"
                title: "Wi-Fi"
                status: root.wifiConnected ? (root.wifiBackend?.currentNetwork?.name || "Connected")
                    : root.wifiBackend?.wifiEnabled ? "Disconnected" : "Off"
                connected: root.wifiConnected
                onClicked: root.panelRequested("wifi")
            }
            NetworkTile {
                Layout.fillWidth: true
                glyph: "lan"
                title: "Ethernet"
                status: root.wiredConnected ? "Connected" : "Unplugged"
                connected: root.wiredConnected
                onClicked: root.panelRequested("ethernet")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            ShellText {
                Layout.fillWidth: true
                text: "Output volume"
                font.pixelSize: Design.fontBody
                color: Colours.onSurface
            }
            ShellText {
                readout: true
                text: Math.round((root.audioBackend?.masterVolume ?? 0) * 100) + "%"
                font.pixelSize: Design.fontLabel
                color: AppearanceStyle.questAccent("audio")
            }
        }
        Slider {
            id: level
            Layout.fillWidth: true
            implicitHeight: 24
            value: root.audioBackend?.masterVolume ?? 0
            onMoved: root.audioBackend?.setMasterVolume(value)
            Accessible.name: "Output volume"
            background: Rectangle {
                x: level.leftPadding
                y: level.topPadding + level.availableHeight / 2 - 3
                width: level.availableWidth
                height: 6
                color: AppearanceStyle.questWell
                Rectangle {
                    width: parent.width * level.visualPosition
                    height: parent.height
                    color: AppearanceStyle.questAccent("audio")
                }
            }
            handle: Rectangle {
                x: level.leftPadding + level.visualPosition * (level.availableWidth - width)
                y: level.topPadding + level.availableHeight / 2 - height / 2
                width: 13
                height: 13
                color: AppearanceStyle.questAccent("audio")
                border.width: level.visualFocus ? 2 : 0
                border.color: Colours.onPrimary
            }
        }
        RowLayout {
            AtlasButton {
                text: root.audioBackend?.masterMuted ? "Unmute" : "Mute"
                onClicked: root.audioBackend?.setMasterMuted(!root.audioBackend.masterMuted)
            }
            AtlasButton {
                text: "Audio settings"
                onClicked: root.panelRequested("audio")
            }
        }
    }

    component NetworkTile: AbstractButton {
        id: tile
        required property string glyph
        required property string title
        required property string status
        required property bool connected
        implicitHeight: 57
        Accessible.name: title + ", " + status
        background: ShellTile {
            color: tile.connected ? AppearanceStyle.questFace(AppearanceStyle.questWell, Colours.secondary, 0.15)
                : AppearanceStyle.questWell
            accent: tile.hovered || tile.visualFocus ? Colours.primary : AppearanceStyle.questSeam
        }
        contentItem: RowLayout {
            spacing: 4
            ShellText {
                Layout.leftMargin: 7
                symbol: tile.glyph
                font.pixelSize: 23
                color: tile.connected ? Colours.secondary : Colours.onSurfaceVariant
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                ShellText {
                    Layout.fillWidth: true
                    text: tile.title
                    font.pixelSize: Design.fontBody
                    font.bold: true
                    color: Colours.onSurface
                }
                ShellText {
                    Layout.fillWidth: true
                    text: tile.status
                    elide: Text.ElideRight
                    font.pixelSize: Design.fontLabel
                    color: Colours.onSurfaceVariant
                }
            }
        }
    }
}
