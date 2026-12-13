import QtQuick
import QtQuick.Layouts
import "../"

Item {
    id: root
    required property var resources
    signal detailsRequested()
    implicitWidth: 692
    implicitHeight: metrics.implicitHeight
    readonly property var cascadeBands: [metrics]
    readonly property var records: resources ? [
        { name: "CPU", available: resources.cpuState === "populated", level: resources.cpuFraction, unit: "Processor load" },
        { name: "Memory", available: resources.memoryState === "populated", level: resources.memoryFraction,
            unit: resources.formatBytes(resources.memoryUsedBytes) + " of " + resources.formatBytes(resources.memoryTotalBytes) },
        { name: "Storage", available: resources.storageState === "populated", level: resources.storageFraction,
            unit: resources.formatBytes(resources.storageTotalBytes - resources.storageUsedBytes) + " free" },
        { name: "Network", available: resources.networkState === "populated",
            direction: resources.formatRate(resources.netRxRate) + " ↓",
            unit: resources.formatRate(resources.netTxRate) + " ↑" }
    ] : []

    GridLayout {
        id: metrics
        anchors { top: parent.top; left: parent.left; right: parent.right }
        columns: 2
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: root.records
            delegate: ShellTile {
                id: metric
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 250
                Layout.preferredHeight: 112
                color: AppearanceStyle.questWell
                accent: AppearanceStyle.questSeam
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3
                    ShellText { text: metric.modelData.name; font.pixelSize: Design.fontLabel; color: Colours.onSurface }
                    ShellText {
                        Layout.fillWidth: true
                        readout: true
                        text: !metric.modelData.available ? "—" : metric.modelData.level === undefined
                            ? metric.modelData.direction : root.resources.formatPercent(metric.modelData.level)
                        font.pixelSize: 21
                        elide: Text.ElideRight
                        color: Colours.primary
                    }
                    ShellText {
                        Layout.fillWidth: true
                        text: metric.modelData.available ? metric.modelData.unit : "Unavailable"
                        font.pixelSize: Design.fontLabel
                        elide: Text.ElideRight
                        color: Colours.onSurfaceVariant
                    }
                    Row {
                        id: meter
                        Layout.fillWidth: true
                        visible: metric.modelData.level !== undefined
                        height: 7
                        spacing: 2
                        Repeater {
                            model: 20
                            Rectangle {
                                required property int index
                                width: Math.max(1, (meter.width - 19 * meter.spacing) / 20)
                                height: 7
                                color: metric.modelData.available && index < Math.round(metric.modelData.level * 20)
                                    ? Colours.primary : Colours.surfaceVariant
                            }
                        }
                    }
                    AtlasButton {
                        visible: root.width < 510 && metric.modelData.name === "Network"
                        text: "System details"
                        onClicked: root.detailsRequested()
                    }
                }
            }
        }
    }
}
