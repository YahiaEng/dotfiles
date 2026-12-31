import QtQuick
import QtQuick.Layouts
import Quickshell
import "../"

Flickable {
    id: systemPanel
    property var scheme: Colours
    required property var resources
    required property var player
    required property var sound
    required property var wifi
    required property var bluetooth
    required property int mediaIndex
    required property int performanceIndex
    signal panelRequested(string panel)
    signal tabRequested(int index)
    property var cascadeBands: [activityBox, soundBox, toolbox].filter(box => box.visible)
    implicitWidth: 665
    implicitHeight: 335
    contentHeight: cards.implicitHeight + 12
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    SystemClock { id: clock; precision: SystemClock.Minutes }

    component GroupBox: ColumnLayout {
        id: box
        property string caption
        property string glyph
        default property alias body: lines.data
        spacing: 0
        Rectangle {
            Layout.fillWidth: true
            height: 29
            color: systemPanel.scheme.secondaryContainer
            HomeBevel { scheme: systemPanel.scheme; anchors.fill: parent; face: parent.color }
            Row {
                anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 7
                HomeIcon { width: 18; height: 18; glyph: box.glyph }
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: box.caption
                    fontRole: "heading"
                    font.pixelSize: 17
                    color: systemPanel.scheme.onSecondaryContainer
                }
            }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: lines.implicitHeight + 20
            HomeBevel { scheme: systemPanel.scheme; anchors.fill: parent; inset: true; face: systemPanel.scheme.surface }
            ColumnLayout {
                id: lines
                width: Math.max(1, parent.width - 22)
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                spacing: 8
            }
        }
    }

    component StatusMeter: ColumnLayout {
        id: meter
        required property string label
        required property real fraction
        property string value: systemPanel.resources?.formatPercent(fraction) || "—"
        Layout.fillWidth: true
        spacing: 3
        RowLayout {
            Layout.fillWidth: true
            ShellText { Layout.fillWidth: true; text: meter.label; color: systemPanel.scheme.onSurface }
            ShellText { text: meter.value; color: systemPanel.scheme.onSurface; fontRole: "readout"; font.pixelSize: 16 }
        }
        Item {
            Layout.fillWidth: true
            height: 17
            HomeBevel { scheme: systemPanel.scheme; anchors.fill: parent; inset: true; face: systemPanel.scheme.surfaceVariant }
            Row {
                id: blocks
                anchors.fill: parent
                anchors.margins: 3
                spacing: 2
                Repeater {
                    model: 20
                    Rectangle {
                        required property int index
                        width: Math.max(0, (blocks.width - 38) / 20)
                        height: blocks.height
                        color: index < Math.round(meter.fraction * 20) ? systemPanel.scheme.primary : "transparent"
                    }
                }
            }
        }
    }

    component LinkButton: AtlasButton {
        scheme: systemPanel.scheme
        id: link
        property string glyph
        property string detail
        Layout.fillWidth: true
        implicitHeight: 45
        contentItem: RowLayout {
            spacing: 8
            HomeIcon { glyph: link.glyph; Layout.preferredWidth: 24; Layout.preferredHeight: 24 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                ShellText {
                    Layout.fillWidth: true
                    text: link.text
                    fontRole: "heading"
                    font.pixelSize: 17
                    elide: Text.ElideRight
                    color: systemPanel.scheme.onSurface
                }
                ShellText {
                    Layout.fillWidth: true
                    text: link.detail
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    color: systemPanel.scheme.onSurfaceVariant
                }
            }
            ShellText { text: "›"; font.pixelSize: 19; color: systemPanel.scheme.onSurface }
        }
    }

    GridLayout {
        id: cards
        columns: systemPanel.width < 533 ? 1 : 2
        width: Math.max(1, systemPanel.width - 6)
        columnSpacing: 12
        rowSpacing: 8

        GroupBox {
            id: activityBox
            Layout.fillWidth: true
            Layout.preferredWidth: 365
            caption: "System monitor"
            glyph: "developer_board"
            StatusMeter { label: "Processor"; fraction: systemPanel.resources?.cpuFraction || 0 }
            StatusMeter { label: "Memory"; fraction: systemPanel.resources?.memoryFraction || 0 }
            ShellText {
                Layout.fillWidth: true
                text: "Uptime  " + (systemPanel.resources?.uptimeText || "—")
                fontRole: "readout"
                font.pixelSize: 15
                color: systemPanel.scheme.onSurfaceVariant
                elide: Text.ElideRight
            }
        }
        GroupBox {
            id: toolbox
            Layout.fillWidth: true
            Layout.preferredWidth: 225
            Layout.rowSpan: cards.columns > 1 ? 2 : 1
            Layout.alignment: Qt.AlignTop
            caption: "Control panel"
            glyph: "tools"
            LinkButton {
                text: "Sound mixer"; glyph: "volume_up"
                detail: systemPanel.sound?.masterMuted ? "Muted" : "Playback and recording"
                onClicked: systemPanel.panelRequested("audio")
            }
            LinkButton {
                text: "Network"; glyph: "wifi"
                detail: systemPanel.wifi?.wifiEnabled ? "Wi-Fi radio on" : "Wi-Fi radio off"
                onClicked: systemPanel.panelRequested("wifi")
            }
            LinkButton {
                text: "Bluetooth"; glyph: "bluetooth"
                detail: systemPanel.bluetooth?.adapterEnabled ? "Adapter on" : "Adapter off"
                onClicked: systemPanel.panelRequested("bluetooth")
            }
            LinkButton {
                text: "Notification mailbox"; glyph: "mail"
                detail: "Inbox and controls"
                onClicked: systemPanel.panelRequested("quest-inbox")
            }
        }
        GroupBox {
            id: soundBox
            Layout.fillWidth: true
            caption: "Media deck"
            glyph: "music_note"
            LinkButton {
                text: systemPanel.player?.hasPlayer ? systemPanel.player.displayTitle : "No active player"
                detail: systemPanel.player?.displayArtist || "Open media controls"
                glyph: "audio"
                onClicked: systemPanel.tabRequested(systemPanel.mediaIndex)
            }
        }
        RowLayout {
            Layout.columnSpan: cards.columns
            Layout.fillWidth: true
            HomeBevel {
                scheme: systemPanel.scheme
                Layout.fillWidth: true
                implicitHeight: 28
                inset: true
                face: systemPanel.scheme.surface
                ShellText {
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(clock.date, "ddd d MMM  ·  HH:mm")
                    fontRole: "readout"
                    font.pixelSize: 16
                    color: systemPanel.scheme.onSurface
                }
            }
            AtlasButton { scheme: systemPanel.scheme; text: "Performance details"; onClicked: systemPanel.tabRequested(systemPanel.performanceIndex) }
        }
    }
}
