import QtQuick
import QtQuick.Controls

ComboBox {
    id: choice
    required property color accent
    implicitHeight: 40
    leftPadding: 12
    rightPadding: 32
    palette.window: "#20333a"
    palette.base: "#263a41"
    palette.button: "#263a41"
    palette.text: "#f4f4ef"
    palette.buttonText: palette.text
    palette.windowText: palette.text
    palette.highlight: accent
    palette.highlightedText: accent.hslLightness > 0.55 ? "#18242b" : "#ffffff"

    background: Rectangle {
        radius: 8
        color: choice.hovered ? "#30464e" : "#263a41"
        border.color: choice.activeFocus ? choice.accent : "#546a72"
    }
    indicator: Text {
        x: choice.width - width - 13
        anchors.verticalCenter: parent.verticalCenter
        color: choice.accent
        text: "▾"
        font.pixelSize: 15
    }
}
