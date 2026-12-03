import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: desktop
    required property var weather
    required property var media
    property bool editing: false
    readonly property bool weatherEnabled: DesktopLayout.enabled(screen, "weather")
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "atlas-desktop"
    WlrLayershell.layer: editing ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function finish() { DesktopLayout.editingOutput = ""; }
    Component.onCompleted: if (editing) Qt.callLater(() => canvas.forceActiveFocus())
    Shortcut { sequence: "Escape"; enabled: desktop.editing && desktop.visible; onActivated: desktop.finish() }
    onVisibleChanged: if (!visible && editing) finish()


    Item {
        id: canvas
        anchors.fill: parent
        focus: desktop.editing
        Keys.onEscapePressed: desktop.finish()
        Rectangle { anchors.fill: parent; color: Qt.alpha(Colours.surface, 0.34); visible: desktop.editing }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: desktopMenu.visible ? Qt.LeftButton | Qt.RightButton : Qt.RightButton
            onClicked: event => {
                desktopMenu.visible = event.button === Qt.RightButton;
                desktopMenu.x = Math.max(0, Math.min(width - desktopMenu.width, event.x));
                desktopMenu.y = Math.max(0, Math.min(height - desktopMenu.height, event.y));
            }
        }
        AtlasButton {
            id: desktopMenu
            z: 2
            visible: false
            text: "Edit desktop widgets"
            onClicked: {
                visible = false;
                DesktopLayout.editingOutput = desktop.screen.name;
            }
        }

        Repeater {
            model: ["weather", "clock", "media"]
            Loader {
                id: slot
                required property string modelData
                active: DesktopLayout.enabled(desktop.screen, modelData)
                readonly property var saved: DesktopLayout.state(desktop.screen, modelData)
                readonly property string corner: Prefs.getValue("weather.corners")[DesktopLayout.identity(desktop.screen)] || "top-right"
                readonly property real fractionX: saved.x ?? (modelData === "weather" ? (corner.endsWith("right") ? 1 : 0) : 0)
                readonly property real fractionY: saved.y ?? (modelData === "weather" ? (corner.startsWith("bottom") ? 1 : 0) : modelData === "media" ? 1 : 0)
                readonly property real inset: 14
                readonly property real travelX: Math.max(0, canvas.width - width - inset * 2)
                readonly property real travelY: Math.max(0, canvas.height - height - inset * 2)
                x: inset + Math.max(0, Math.min(travelX, fractionX * travelX + (item?.dragX ?? 0)))
                y: inset + Math.max(0, Math.min(travelY, fractionY * travelY + (item?.dragY ?? 0)))
                width: Math.min(Math.max(1, canvas.width - inset * 2), saved.large ? 320 : 238)
                sourceComponent: Rectangle {
                    id: card
                    property real dragX: 0
                    property real dragY: 0
                    property bool expanded: false
                    implicitHeight: content.implicitHeight + 28
                    radius: 16
                    color: Qt.alpha(Colours.surface, 0.95)
                    border.color: desktop.editing ? Colours.primary : Colours.outlineVariant
                    Column {
                        id: content
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 5
                        Row {
                            width: parent.width
                            spacing: 8
                            ShellText {
                                text: slot.modelData === "weather" ? "partly_cloudy_day" : slot.modelData === "clock" ? "schedule" : "music_note"
                                font.family: Design.symbolFontFamily; color: Colours.primary; font.pixelSize: 18
                            }
                            ShellText {
                                text: slot.modelData === "weather" ? "Weather" : slot.modelData === "clock" ? "Clock" : "Now playing"
                                color: Colours.onSurfaceVariant; font.pixelSize: 14
                            }
                        }
                        Loader {
                            width: parent.width
                            sourceComponent: slot.modelData === "clock" ? clockBody : slot.modelData === "weather" ? weatherBody : musicBody
                        }
                        Component {
                            id: clockBody
                            Column {
                                SystemClock { id: clock; precision: SystemClock.Minutes }
                                ShellText { text: Qt.formatTime(clock.date, Qt.locale().timeFormat(Locale.ShortFormat)); font.pixelSize: slot.saved.large ? 41 : 31; color: Colours.onSurface }
                                ShellText { text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: Colours.onSurfaceVariant }
                            }
                        }
                        Component {
                            id: weatherBody
                            Column {
                                spacing: 4
                                AtlasButton {
                                    width: parent.width
                                    text: desktop.weather.current ? desktop.weather.formatTemperature(desktop.weather.current.temperature) + "  ·  " + desktop.weather.current.label : "Forecast unavailable"
                                    onClicked: card.expanded = !card.expanded
                                }
                                Repeater {
                                    model: card.expanded ? desktop.weather.hourlyWindow.slice(0, 4) : []
                                    ShellText { required property var modelData; text: desktop.weather.formatHourLabel(modelData.time) + "   " + desktop.weather.formatTemperature(modelData.temperature) + "   " + modelData.label; color: Colours.onSurface }
                                }
                                ShellText {
                                    visible: card.expanded; width: parent.width; wrapMode: Text.Wrap
                                    text: desktop.weather.hasPayload ? (desktop.weather.isStale ? "Cached · " : "") + "Updated " + desktop.weather.formatAge(desktop.weather.ageMs) + " ago" : "Waiting for weather data"
                                    color: Colours.onSurfaceVariant
                                }
                            }
                        }
                        Component {
                            id: musicBody
                            Column {
                                ShellText { width: parent.width; elide: Text.ElideRight; text: desktop.media.activePlayer ? desktop.media.displayTitle : "No active player"; font.pixelSize: slot.saved.large ? 23 : 18; color: Colours.onSurface }
                                ShellText { width: parent.width; elide: Text.ElideRight; text: desktop.media.displayArtist; visible: !!text; color: Colours.onSurfaceVariant }
                                Row {
                                    spacing: 4
                                    SurfaceAction { glyph: "skip_previous"; hint: "Previous track"; enabled: desktop.media.canGoPrevious; onClicked: desktop.media.previousTrack() }
                                    SurfaceAction { glyph: desktop.media.playing ? "pause" : "play_arrow"; hint: desktop.media.playing ? "Pause" : "Play"; enabled: desktop.media.canTogglePlaying; onClicked: desktop.media.playPause() }
                                    SurfaceAction { glyph: "skip_next"; hint: "Next track"; enabled: desktop.media.canGoNext; onClicked: desktop.media.nextTrack() }
                                }
                            }
                        }
                        Row {
                            visible: desktop.editing
                            spacing: 6
                            SurfaceAction { glyph: "aspect_ratio"; hint: "Change widget size"; onClicked: DesktopLayout.update(desktop.screen, slot.modelData, {large: !slot.saved.large}) }
                            SurfaceAction { glyph: "remove"; hint: "Remove widget"; onClicked: DesktopLayout.update(desktop.screen, slot.modelData, {enabled: false}) }
                        }
                    }
                    MouseArea {
                        anchors { left: parent.left; right: parent.right; top: parent.top }
                        height: 40
                        enabled: desktop.editing
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property point origin
                        onPressed: event => origin = mapToItem(canvas, event.x, event.y)
                        onPositionChanged: event => {
                            if (!pressed) return;
                            const point = mapToItem(canvas, event.x, event.y);
                            card.dragX = point.x - origin.x;
                            card.dragY = point.y - origin.y;
                        }
                        onReleased: {
                            const x = slot.travelX ? (slot.x - slot.inset) / slot.travelX : 0;
                            const y = slot.travelY ? (slot.y - slot.inset) / slot.travelY : 0;
                            DesktopLayout.update(desktop.screen, slot.modelData, {x, y});
                            card.dragX = 0; card.dragY = 0;
                        }
                        onCanceled: { card.dragX = 0; card.dragY = 0; }
                    }
                }
            }
        }

        Rectangle {
            visible: desktop.editing
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            width: Math.min(parent.width - 12, tools.childrenRect.width + 16)
            height: tools.implicitHeight + 16
            radius: 14; color: Colours.surfaceContainerHigh; border.color: Colours.outline
            Flow {
                id: tools
                anchors { left: parent.left; top: parent.top; margins: 8 }
                width: Math.min(420, canvas.width - 28)
                spacing: 4
                Repeater {
                    model: ["weather", "clock", "media"]
                    SurfaceAction {
                        required property string modelData
                        glyph: "add"; text: modelData === "media" ? "Player" : modelData === "weather" ? "Weather" : "Clock"
                        enabled: !DesktopLayout.enabled(desktop.screen, modelData)
                        onClicked: DesktopLayout.update(desktop.screen, modelData, {enabled: true})
                    }
                }
                SurfaceAction { glyph: "restart_alt"; hint: "Reset this display"; onClicked: DesktopLayout.reset(desktop.screen) }
                SurfaceAction { text: "Done"; emphasized: true; onClicked: desktop.finish() }
            }
        }
    }
}
