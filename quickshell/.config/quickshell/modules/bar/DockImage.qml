import QtQuick
import "../"

Image {
    required property string artwork
    required property bool raised
    source: Qt.resolvedUrl("../../assets/macos/" + artwork + ".svg")
    anchors.centerIn: parent
    property real lift: raised ? -6 : -2
    width: raised ? 64 : 55
    height: width
    Behavior on width { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.emphasizedOutDuration; easing.type: Easing.OutCubic } }
    anchors.verticalCenterOffset: lift
    Behavior on lift { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.emphasizedOutDuration; easing.type: Easing.OutCubic } }
}
