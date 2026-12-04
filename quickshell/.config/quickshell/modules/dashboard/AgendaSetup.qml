import QtQuick
import ".."

AtlasButton {
    visible: !Agenda.path
    text: "Set up agenda"
    font.pixelSize: 11
    onClicked: Agenda.setup()
}
