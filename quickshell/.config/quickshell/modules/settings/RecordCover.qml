import QtQuick
import QtQuick.Effects

// Filter the tinted sleeve before rotating it. Transparent texels around
// the print give the outer silhouette the same smoothing as interior lines.
Item {
    id: cover
    required property int number
    required property color ink
    required property real tint
    Item {
        anchors.fill: parent
        anchors.margins: -2
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(392, 392)
        layer.effect: MultiEffect {
            colorization: cover.tint
            colorizationColor: cover.ink
        }
        Image {
            anchors.fill: parent
            anchors.margins: 2
            source: "../../assets/settings/sleeve-" + cover.number + ".webp"
            mipmap: true
        }
    }
}
