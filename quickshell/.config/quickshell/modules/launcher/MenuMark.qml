import QtQuick
import QtQuick.Controls.impl as Controls
import ".."

Item {
    id: mark
    required property var node
    required property color ink
    readonly property bool ready: !!node.mark && (AppearanceStyle.homeComputer || symbol.status === Image.Ready)
    visible: ready
    width: AppearanceStyle.homeComputer ? 21 : AppearanceStyle.pixel ? 20 : 18
    height: width

    Loader {
        anchors.fill: parent
        active: AppearanceStyle.homeComputer && !!mark.node.mark
        sourceComponent: HomeIcon { glyph: mark.node.mark ?? "" }
    }
    Controls.IconImage {
        id: symbol
        anchors.fill: parent
        visible: !AppearanceStyle.homeComputer
        color: mark.ink
        source: mark.node.mark && !AppearanceStyle.homeComputer
            ? Qt.resolvedUrl("icons/themed/" + AppearanceStyle.desktop + "/" + mark.node.mark + ".png") : ""
        smooth: !AppearanceStyle.pixel
        sourceSize: Qt.size(mark.width, mark.height)
    }
}
