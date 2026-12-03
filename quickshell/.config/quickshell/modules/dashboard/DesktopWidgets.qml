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
    readonly property var catalog: [
        { id: "clock", label: "Clock", glyph: "schedule", x: 0, y: 0 },
        { id: "weather", label: "Weather", glyph: "partly_cloudy_day", x: 1, y: 0 },
        { id: "media", label: "Player", glyph: "music_note", x: 0, y: 1 },
        { id: "calendar", label: "Calendar", glyph: "calendar_month", x: .5, y: 0 },
        { id: "uptime", label: "Uptime", glyph: "timer", x: 0, y: .5 },
        { id: "dial", label: "Analog clock", glyph: "watch", x: 1, y: .5 },
        { id: "landscape", label: "Alpine print", glyph: "landscape", x: .5, y: .65 }
    ]
    readonly property bool grid: Prefs.getValue("desktop.grid")
    property bool manipulating: false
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
        Loader {
            anchors.fill: parent
            active: desktop.editing && desktop.grid
            sourceComponent: Canvas {
                property color line: Qt.alpha(Colours.onSurface, .22)
                onLineChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset(); ctx.strokeStyle = line; ctx.beginPath();
                    for (let x = .5; x < width; x += 24) { ctx.moveTo(x, 0); ctx.lineTo(x, height); }
                    for (let y = .5; y < height; y += 24) { ctx.moveTo(0, y); ctx.lineTo(width, y); }
                    ctx.stroke();
                }
            }
        }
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
            model: desktop.catalog
            Loader {
                id: slot
                required property var modelData
                readonly property string kind: modelData.id
                active: desktop.visible && DesktopLayout.enabled(desktop.screen, kind)
                readonly property var saved: DesktopLayout.state(desktop.screen, kind)
                readonly property string corner: Prefs.getValue("weather.corners")[DesktopLayout.identity(desktop.screen)] || "top-right"
                readonly property real fractionX: saved.x ?? (kind === "weather" ? Number(corner.endsWith("right")) : modelData.x)
                readonly property real fractionY: saved.y ?? (kind === "weather" ? Number(corner.startsWith("bottom")) : modelData.y)
                property var live: null
                width: live?.width ?? Math.min(canvas.width, saved.width || (saved.large ? 320 : 238))
                height: live?.height ?? Math.min(canvas.height, saved.height || item?.implicitHeight || 120)
                x: live?.x ?? Math.round(fractionX * (canvas.width - width))
                y: live?.y ?? Math.round(fractionY * (canvas.height - height))
                sourceComponent: Rectangle {
                    id: card
                    property bool expanded: false
                    implicitHeight: content.implicitHeight + 28
                    clip: true
                    radius: 16
                    color: Qt.alpha(Colours.surface, 0.95)
                    border.color: desktop.editing ? Colours.primary : Colours.outlineVariant
                    Column {
                        id: content
                        width: Math.max(164, Math.min(310, card.width - 28))
                        scale: Math.min((card.width - 20) / width, (card.height - 16) / Math.max(1, implicitHeight))
                        anchors.centerIn: parent
                        transformOrigin: Item.Center
                        spacing: 5
                        Row {
                            width: parent.width
                            spacing: 8
                            ShellText {
                                text: slot.modelData.glyph
                                font.family: Design.symbolFontFamily; color: Colours.primary; font.pixelSize: 18
                            }
                            ShellText {
                                text: slot.modelData.label
                                color: Colours.onSurfaceVariant; font.pixelSize: 14
                            }
                        }
                        Loader {
                            width: parent.width
                            sourceComponent: {
                                switch (slot.kind) {
                                case "clock": return clockBody;
                                case "weather": return weatherBody;
                                case "media": return musicBody;
                                case "calendar": return calendarBody;
                                case "uptime": return uptimeBody;
                                default: return artBody;
                                }
                            }
                            Component { id: calendarBody; WidgetCalendar {} }
                            Component { id: uptimeBody; WidgetUptime {} }
                            Component { id: artBody; WidgetArt { dial: slot.kind === "dial" } }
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
                    }
                    MouseArea {
                        id: grip
                        anchors.fill: parent
                        enabled: desktop.editing
                        hoverEnabled: true
                        property int edges: 0
                        property point origin
                        property rect initial
                        function hit(x, y) {
                            return (x < 12 ? 1 : x > width - 12 ? 2 : 0)
                                | (y < 12 ? 4 : y > height - 12 ? 8 : 0);
                        }
                        readonly property int hoverEdges: pressed ? edges : hit(mouseX, mouseY)
                        cursorShape: hoverEdges === 5 || hoverEdges === 10 ? Qt.SizeFDiagCursor
                            : hoverEdges === 6 || hoverEdges === 9 ? Qt.SizeBDiagCursor
                            : hoverEdges & 3 ? Qt.SizeHorCursor : hoverEdges & 12 ? Qt.SizeVerCursor
                            : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        function clamp(v, min, max) { return Math.min(max, Math.max(min, v)); }
                        function snap(value) { return desktop.grid ? Math.round(value / 24) * 24 : Math.round(value); }
                        onPressed: e => {
                            edges = hit(e.x, e.y);
                            origin = mapToItem(canvas, e.x, e.y);
                            initial = Qt.rect(slot.x, slot.y, slot.width, slot.height);
                            desktop.manipulating = true;
                        }
                        onPositionChanged: e => {
                            if (!pressed) return;
                            const point = mapToItem(canvas, e.x, e.y);
                            const dx = point.x - origin.x, dy = point.y - origin.y;
                            let x = initial.x, y = initial.y, right = x + initial.width, bottom = y + initial.height;
                            if (!edges) {
                                x = clamp(snap(x + dx), 0, canvas.width - initial.width);
                                y = clamp(snap(y + dy), 0, canvas.height - initial.height);
                                slot.live = Qt.rect(x, y, initial.width, initial.height);
                            } else {
                                const minW = Math.min(168, canvas.width), minH = Math.min(84, canvas.height);
                                if (edges & 1) x = clamp(snap(x + dx), 0, right - minW);
                                if (edges & 2) right = clamp(snap(right + dx), x + minW, canvas.width);
                                if (edges & 4) y = clamp(snap(y + dy), 0, bottom - minH);
                                if (edges & 8) bottom = clamp(snap(bottom + dy), y + minH, canvas.height);
                                slot.live = Qt.rect(x, y, right - x, bottom - y);
                            }
                        }
                        onReleased: {
                            if (slot.live) {
                                const patch = {x: slot.x / Math.max(1, canvas.width - slot.width),
                                               y: slot.y / Math.max(1, canvas.height - slot.height)};
                                if (edges) { patch.width = slot.width; patch.height = slot.height; }
                                DesktopLayout.update(desktop.screen, slot.kind, patch);
                                InterfaceSounds.play(edges ? "resize" : "place");
                            }
                            slot.live = null; desktop.manipulating = false;
                        }
                        onCanceled: { slot.live = null; desktop.manipulating = false; }
                    }
                    SurfaceAction {
                        visible: desktop.editing
                        anchors { top: parent.top; right: parent.right; margins: 13 }
                        glyph: "remove"; hint: "Remove " + slot.modelData.label
                        onClicked: DesktopLayout.update(desktop.screen, slot.kind, {enabled: false})
                    }
                    Rectangle {
                        visible: desktop.editing
                        width: 7; height: 7; radius: 2; color: Colours.primary
                        anchors { bottom: parent.bottom; right: parent.right; margins: 5 }
                    }
                }
            }
        }

        Rectangle {
            visible: desktop.editing && !desktop.manipulating
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            width: Math.min(parent.width - 12, tools.childrenRect.width + 16)
            height: tools.implicitHeight + 16
            radius: 14; color: Colours.surfaceContainerHigh; border.color: Colours.outline
            Flow {
                id: tools
                anchors { left: parent.left; top: parent.top; margins: 8 }
                width: Math.min(1000, canvas.width - 28)
                spacing: 4
                Repeater {
                    model: desktop.catalog
                    SurfaceAction {
                        required property var modelData
                        glyph: modelData.glyph; text: modelData.label
                        enabled: !DesktopLayout.enabled(desktop.screen, modelData.id)
                        onClicked: DesktopLayout.update(desktop.screen, modelData.id, {enabled: true})
                    }
                }
                SurfaceAction {
                    glyph: "grid_on"; text: "Grid"; checked: desktop.grid
                    onClicked: Prefs.setValue("desktop.grid", !desktop.grid)
                }
                SurfaceAction { glyph: "restart_alt"; hint: "Reset this display"; onClicked: DesktopLayout.reset(desktop.screen) }
                SurfaceAction { text: "Done"; emphasized: true; onClicked: desktop.finish() }
            }
        }
    }
}
