import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic

Basic.ComboBox {
    id: choice
    required property color accent
    implicitHeight: 44
    leftPadding: 14
    rightPadding: 40
    font.family: "Noto Sans"
    font.pixelSize: 16
    hoverEnabled: true
    palette.text: "#f0f2ee"
    palette.buttonText: "#f0f2ee"
    palette.windowText: "#f0f2ee"
    palette.base: "#232c30"
    palette.window: "#232c30"
    palette.highlight: "#37474b"
    palette.highlightedText: "#f0f2ee"
    background: Rectangle {
        radius: 7
        color: choice.hovered || choice.popup.visible ? "#2a3438" : "#20282b"
        border.color: choice.activeFocus ? choice.accent : "#475358"
    }
    indicator: Canvas {
        x: choice.width - 28
        anchors.verticalCenter: parent.verticalCenter
        width: 12; height: 8
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0,0,width,height);
            ctx.strokeStyle = "#c0cbc8"; ctx.lineWidth = 1.6;
            ctx.beginPath(); ctx.moveTo(1,1); ctx.lineTo(6,6); ctx.lineTo(11,1); ctx.stroke();
        }
    }
    delegate: Basic.ItemDelegate {
        required property int index
        width: choice.popup.availableWidth
        height: 42
        highlighted: choice.highlightedIndex === index
        contentItem: Text {
            text: choice.textAt(index)
            color: index === choice.currentIndex ? choice.accent : "#f0f2ee"
            font: choice.font
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 5
            color: parent.highlighted || parent.hovered ? "#37474b" : "transparent"
        }
    }
    popup.background: Rectangle {
        radius: 8
        color: "#20292c"
        border.color: "#546268"
    }
}
