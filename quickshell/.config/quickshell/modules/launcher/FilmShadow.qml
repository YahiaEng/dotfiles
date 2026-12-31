import QtQuick

// A single nine-slice texture for all of the moving stock and control shadows.
BorderImage {
    required property int extent
    required property int drop
    anchors.margins: -extent
    anchors.topMargin: drop - extent
    anchors.bottomMargin: -drop - extent
    source: Qt.resolvedUrl("../../assets/film-shadow.svg")
    border { left: 36; right: 36; top: 36; bottom: 36 }
}
