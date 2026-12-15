import QtQuick
import ".."

Image {
    id: mark
    required property var node
    readonly property bool ready: status === Image.Ready
    readonly property string pack: AppearanceStyle.paper && (AppearanceStyle.ink || AppearanceStyle.mode === "dark")
        ? "ink" : AppearanceStyle.desktop
    visible: ready
    width: 24
    height: 24
    source: node.mark ? Qt.resolvedUrl("icons/themed/" + pack + "/" + node.mark + ".png") : ""
    fillMode: Image.PreserveAspectFit
    smooth: !AppearanceStyle.pixel
    mipmap: smooth
}
