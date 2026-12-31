import QtQuick
import "../"
import "../dashboard"

Column {
    id: details
    spacing: 12
    Item {
        width: parent.width; height: 64
        Column {
            ShellText {
                text: BarBattery.label
                font.pixelSize: 35
                color: Colours.onSurface
            }
            ShellText {
                text: BarBattery.status
                color: charge.ink
                font.weight: Font.DemiBold
            }
        }
        BatteryGauge {
            id: charge
            implicitWidth: 80
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Row {
        spacing: 2
        Repeater {
            model: 10
            Rectangle {
                required property int index
                width: (details.width - 18) / 10
                height: 8; radius: 2
                color: Qt.alpha(Colours.onSurface, 0.13)
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, BarBattery.percent / 10 - index))
                    height: parent.height; radius: 2
                    color: charge.ink
                }
            }
        }
    }
    Item {
        width: parent.width; height: 20
        Repeater {
            model: 3
            ShellText {
                required property int index
                x: index * (parent.width - width) / 2
                text: index * 50 + "%"
                font.pixelSize: 13
                color: Colours.onSurfaceVariant
            }
        }
    }
}
