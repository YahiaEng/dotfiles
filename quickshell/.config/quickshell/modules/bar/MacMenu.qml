import QtQuick
import QtQuick.Controls
import "../"
import Quickshell

AtlasMenu {
    id: menu
    property string category: ""
    property var owner: null
    // Only apps that export actions can populate their native menu groups.
    onAboutToShow: if (owner) owner.readMenu()
    Instantiator {
        model: menu.visible && menu.owner ? menu.owner.entries.filter(entry =>
            !menu.category || entry.label.startsWith(menu.category + " › ")) : []
        MacMenuItem {
            required property var modelData
            text: menu.category ? modelData.label.slice(menu.category.length + 3) : modelData.label
            onTriggered: Quickshell.execDetached([menu.owner.helper, menu.owner.activeId, JSON.stringify(modelData)])
        }
        onObjectAdded: (index, item) => menu.insertItem(index, item)
        onObjectRemoved: (index, item) => menu.removeItem(item)
    }
    popupType: Popup.Window
    width: 254
    padding: 5
    palette: AtlasPalette {}
    background: Rectangle {
        radius: 13
        color: Qt.alpha(BarRoles.surfaceColour, 0.96)
        border.color: Qt.alpha(BarRoles.ink, 0.17)
        GlassRim { anchors.fill: parent; cornerRadius: parent.radius; intensity: 0.55 }
    }
}
