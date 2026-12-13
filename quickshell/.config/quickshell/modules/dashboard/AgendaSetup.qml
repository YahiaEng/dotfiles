import QtQuick
import ".."

AtlasButton {
    visible: !Agenda.path
    text: "Set up agenda"
    font.pixelSize: AppearanceStyle.pixel ? 12 : 11
    onClicked: Agenda.setup()
}
