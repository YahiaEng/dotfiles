import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"

PanelWindow {
    id: card
    required property var backend
    FileView {
        id: windowsDisplays
        path: Compositor.isWeaselway ? Quickshell.env("XDG_RUNTIME_DIR") + "/arch-hyprland-displays-windows" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property string identity: {
        const number = /^Virtual-(\d+)$/.exec(screen?.name || "");
        if (number && Compositor.isWeaselway) {
            const row = windowsDisplays.text().trim().split("\n")[Number(number[1]) - 1];
            if (row) {
                const fields = row.trim().split(/\s+/);
                return fields[7] && fields[7] !== "-" ? fields[7] : fields[0];
            }
        }
        return screen?.serialNumber || screen?.name || "default";
    }
    readonly property var corners: Prefs.getValue("weather.corners") || ({})
    readonly property string corner: corners[identity] || "top-right"
    property bool expanded: false
    readonly property bool editing: !!screen && backend.editingOutput === screen.name
    onEditingChanged: if (editing)
        expanded = true
    anchors.top: corner.startsWith("top")
    anchors.bottom: !anchors.top
    anchors.right: corner.endsWith("right")
    anchors.left: !anchors.right
    margins {
        left: 20
        right: 20
        top: 64
        bottom: 64
    }
    implicitWidth: expanded ? 298 : 188
    implicitHeight: surface.implicitHeight
    mask: Region {
        item: summaryButton
        Region { item: card.expanded ? positioningControls : null }
    }
    exclusiveZone: 0
    WlrLayershell.layer: editing ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.namespace: "atlas-forecast"
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Colours.surface
        border.color: Colours.outline
    }
    Column {
        id: surface
        palette: AtlasPalette {}
        width: parent.width
        padding: 10
        spacing: 4
        ConditionGlyph {
            visible: card.expanded && !!card.backend.current
            anchors.horizontalCenter: parent.horizontalCenter
            symbolName: card.backend.current?.symbol || "help"
            conditionLabel: card.backend.current?.label || ""
            singleToneColor: WeatherPalette.forSymbol(symbolName) || Colours.primary
            layeringEnabled: false
            pixelSize: 30
            opacity: visible ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.standardDuration
                }
            }
        }
        AtlasButton {
            id: summaryButton
            width: parent.width - 20
            text: card.backend.current ? card.backend.formatTemperature(card.backend.current.temperature) + " · " + card.backend.current.label : "Forecast unavailable"
            onClicked: card.expanded = !card.expanded
            Accessible.name: text + (card.expanded ? ", collapse forecast" : ", expand forecast")
        }
        Column {
            visible: card.expanded
            Repeater {
                model: card.expanded ? card.backend.hourlyWindow.slice(0, 4) : []
                ShellText {
                    required property var modelData
                    text: card.backend.formatHourLabel(modelData.time) + "   " + card.backend.formatTemperature(modelData.temperature) + "   " + modelData.label
                    color: Colours.onSurface
                }
            }
            ShellText {
                color: Colours.onSurfaceVariant
                text: card.backend.hasPayload ? (card.backend.isStale ? "Cached · " : "") + "Updated " + card.backend.formatAge(card.backend.ageMs) + " ago" : "Waiting for weather data"
            }
            Row {
                id: positioningControls
                AtlasButton {
                    text: card.editing ? "Move corner" : "Position"
                    onClicked: {
                        if (!card.editing) {
                            card.backend.editCompanion(card.screen.name);
                            return;
                        }
                        const names = ["top-right", "bottom-right", "bottom-left", "top-left"];
                        const positions = Object.assign({}, card.corners);
                        positions[card.identity] = names[(names.indexOf(card.corner) + 1) % names.length];
                        Prefs.setValue("weather.corners", positions);
                    }
                }
                AtlasButton {
                    visible: card.editing
                    text: "Done"
                    onClicked: card.backend.editingOutput = ""
                }
                AtlasButton {
                    text: "Unpin"
                    onClicked: Prefs.setValue("weather.pin", false)
                }
            }
        }
    }
}
