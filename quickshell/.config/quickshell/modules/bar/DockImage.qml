import QtQuick
import "../"

Image {
    required property string artwork
    source: Qt.resolvedUrl("../../assets/macos/" + artwork + ".svg")
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -2
    width: 55
    height: width
    transformOrigin: Item.Bottom
}
