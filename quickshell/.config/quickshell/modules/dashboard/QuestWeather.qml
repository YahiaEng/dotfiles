import QtQuick
import QtQuick.Layouts
import "../"

Item {
    id: root
    required property var backend
    signal detailsRequested()
    readonly property var current: backend?.current
    readonly property var low: backend?.dailyWindow?.[0]?.tempMin
    readonly property var cascadeBands: [forecast, hours]
    implicitWidth: 692
    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 7

        ShellTile {
            id: forecast
            Layout.fillWidth: true
            Layout.preferredHeight: 119
            color: AppearanceStyle.questFace(AppearanceStyle.questWell, AppearanceStyle.questAccent("weather"), 0.09)
            accent: AppearanceStyle.questSeam
            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12
                ShellText {
                    symbol: root.current?.symbol || "partly_cloudy_day"
                    font.pixelSize: 36
                    color: AppearanceStyle.questAccent("weather")
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    ShellText {
                        Layout.fillWidth: true
                        text: root.backend?.cityLabel || "Forecast"
                        font.pixelSize: Design.fontBody
                        elide: Text.ElideRight
                        color: Colours.onSurface
                    }
                    ShellText {
                        readout: true
                        text: root.current ? root.backend.formatTemperature(root.current.temperature) : "—"
                        font.pixelSize: 25
                        color: Colours.primary
                    }
                    ShellText {
                        Layout.fillWidth: true
                        text: root.current ? root.current.label +
                            (Number.isFinite(root.low) ? " · Low " + root.backend.formatTemperature(root.low) : "") : "Forecast unavailable"
                        font.pixelSize: Design.fontLabel
                        elide: Text.ElideRight
                        color: Colours.onSurfaceVariant
                    }
                }
                AtlasButton {
                    visible: root.width < 510
                    text: "Full forecast"
                    onClicked: root.detailsRequested()
                }
            }
        }

        RowLayout {
            id: hours
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: (root.backend?.hourlyWindow ?? []).slice(0, 4)
                ShellTile {
                    id: hour
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 90
                    Layout.preferredHeight: 63
                    color: AppearanceStyle.questWell
                    accent: AppearanceStyle.questSeam
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 7
                        spacing: 1
                        ShellText {
                            readout: true
                            text: root.backend.formatHourLabel(hour.modelData.time)
                            font.pixelSize: Design.fontLabel
                            color: Colours.onSurfaceVariant
                        }
                        ShellText {
                            readout: true
                            text: root.backend.formatTemperature(hour.modelData.temperature)
                            font.pixelSize: Design.fontBody
                            color: Colours.primary
                        }
                    }
                }
            }
        }
    }
}
