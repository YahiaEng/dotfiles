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
        { id: "atlas", label: "Atlas", glyph: "public", x: .18, y: .65 },
        { id: "terrain", label: "Wire terrain", glyph: "grid_4x4", x: .35, y: .25 },
        { id: "rain", label: "Glyph rain", glyph: "terminal", x: .77, y: .32 },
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
    function addWidget(kind) {
        DesktopLayout.update(screen, kind, {enabled: true});
        Qt.callLater(() => {
            const all = Array.from({length: slots.count}, (_, i) => slots.itemAt(i)).filter(slot => slot?.active);
            const tile = all.find(slot => slot.kind === kind);
            if (!tile || tile.saved.x !== undefined) return;
            const others = all.filter(slot => slot !== tile);
            const xs = [tile.x, 0], ys = [tile.y, 0];
            for (const other of others) {
                xs.push(other.x + other.width + 12, other.x - tile.width - 12);
                ys.push(other.y + other.height + 12, other.y - tile.height - 12);
            }
            let best = null, distance = Infinity;
            for (const x of xs) for (const y of ys) {
                if (x < 0 || y < 0 || x + tile.width > canvas.width || y + tile.height > canvas.height) continue;
                if (others.some(o => x < o.x + o.width + 8 && o.x < x + tile.width + 8
                        && y < o.y + o.height + 8 && o.y < y + tile.height + 8)) continue;
                const cost = (x - tile.x) ** 2 + (y - tile.y) ** 2;
                if (cost < distance) { best = {x, y}; distance = cost; }
            }
            if (best) DesktopLayout.update(screen, kind, {
                x: best.x / Math.max(1, canvas.width - tile.width),
                y: best.y / Math.max(1, canvas.height - tile.height)
            });
        });
    }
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
            cursorShape: Qt.ArrowCursor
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
            id: slots
            model: desktop.catalog
            Loader {
                id: slot
                required property var modelData
                readonly property string kind: modelData.id
                readonly property bool printFace: ["atlas", "rain", "terrain", "landscape"].includes(kind)
                active: desktop.visible && DesktopLayout.enabled(desktop.screen, kind)
                readonly property var saved: DesktopLayout.state(desktop.screen, kind)
                readonly property string corner: Prefs.getValue("weather.corners")[DesktopLayout.identity(desktop.screen)] || "top-right"
                readonly property real fractionX: saved.x ?? (kind === "weather" ? Number(corner.endsWith("right")) : modelData.x)
                readonly property real fractionY: saved.y ?? (kind === "weather" ? Number(corner.startsWith("bottom")) : modelData.y)
                property var live: null
                width: live?.width ?? Math.min(canvas.width, saved.width || (saved.large || printFace ? 320 : 238))
                height: live?.height ?? Math.min(canvas.height, saved.height || item?.implicitHeight || 120)
                x: live?.x ?? Math.round(fractionX * (canvas.width - width))
                y: live?.y ?? Math.round(fractionY * (canvas.height - height))
                sourceComponent: Rectangle {
                    id: card
                    property bool expanded: false
                    implicitHeight: content.implicitHeight + 28
                    clip: true
                    radius: slot.printFace ? 10 : 18
                    gradient: Gradient {
                        GradientStop { position: 0; color: slot.kind === "rain" ? "#132622" : Colours.surfaceContainerHigh }
                        GradientStop { position: 1; color: slot.kind === "rain" ? "#071814" : Colours.surface }
                    }
                    border.color: desktop.editing ? Colours.primary : Qt.alpha(Colours.onSurface, .26)
                    HoverHandler { enabled: !desktop.editing; cursorShape: Qt.ArrowCursor }
                    Column {
                        id: content
                        width: Math.max(164, Math.min(310, card.width - 28))
                        scale: Math.min((card.width - 20) / width, (card.height - 16) / Math.max(1, implicitHeight))
                        anchors.centerIn: parent
                        transformOrigin: Item.Center
                        spacing: 9
                        Row {
                            width: parent.width
                            spacing: 8
                            ShellText {
                                text: slot.modelData.glyph
                                font.family: Design.symbolFontFamily; color: Colours.primary; font.pixelSize: 18
                            }
                            ShellText {
                                text: slot.kind === "rain" ? "tty / glyph rain" : slot.modelData.label.toUpperCase()
                                font.family: "monospace"; font.weight: Font.DemiBold
                                font.letterSpacing: 1.3; font.pixelSize: 12
                                color: slot.kind === "rain" ? "#c4efda" : Colours.onSurface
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
                                case "rain": case "terrain": return terminalBody;
                                case "atlas": case "landscape": return printBody;
                                default: return artBody;
                                }
                            }
                            Component { id: calendarBody; WidgetCalendar {} }
                            Component { id: uptimeBody; WidgetUptime {} }
                            Component { id: artBody; WidgetArt {} }
                            Component {
                                id: terminalBody
                                TerminalScene {
                                    terrain: slot.kind === "terrain"
                                    moving: !Prefs.getValue("appearance.staticArtwork") && Motion.motionEnabled
                                        && (desktop.editing || !Compositor.coversDesktopCard(desktop.screen,
                                            canvas.width, canvas.height, slot.x, slot.y, slot.width, slot.height))
                                }
                            }
                            Component {
                                id: printBody
                                Column {
                                    spacing: 6
                                    Image {
                                        width: parent.width
                                        height: width * (slot.kind === "atlas" ? 230 / 480 : 210 / 480)
                                        source: Qt.resolvedUrl("../../assets/widgets/" + (slot.kind === "atlas" ? "atlas.svg" : "alpine.svg"))
                                        sourceSize.width: Math.min(1600, Math.max(480, Math.round(slot.width * 2)))
                                        fillMode: Image.PreserveAspectFit
                                    }
                                    Row {
                                        width: parent.width
                                        ShellText {
                                            width: parent.width * .68
                                            text: slot.kind === "atlas" ? "WORLD  /  LANDMASSES" : "ALPINE  /  DUSK"
                                            color: Colours.onSurfaceVariant; font.family: "monospace"; font.pixelSize: 10
                                        }
                                        ShellText {
                                            width: parent.width * .32; horizontalAlignment: Text.AlignRight
                                            text: slot.kind === "atlas" ? "180°W–180°E" : "SCREEN PRINT"
                                            color: Colours.primary; font.family: "monospace"; font.pixelSize: 9
                                        }
                                    }
                                }
                            }
                        }
                        Component {
                            id: clockBody
                            Column {
                                SystemClock { id: clock; precision: SystemClock.Minutes }
                                ShellText { text: Qt.formatTime(clock.date, Qt.locale().timeFormat(Locale.ShortFormat)); font.family: "monospace"; font.weight: Font.Light; font.pixelSize: 40; color: Colours.primary }
                                ShellText { text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: Colours.onSurfaceVariant }
                            }
                        }
                        Component {
                            id: weatherBody
                            Column {
                                spacing: 4
                                Row {
                                    spacing: 10
                                    ShellText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: desktop.weather.current?.symbol || "cloud"
                                        font.family: Design.symbolFontFamily; font.pixelSize: 36; color: Colours.tertiary
                                    }
                                    ShellText {
                                        text: desktop.weather.current ? desktop.weather.formatTemperature(desktop.weather.current.temperature) : "—"
                                        color: Colours.onSurface; font.pixelSize: 35
                                    }
                                }
                                SurfaceAction {
                                    text: desktop.weather.current?.label || "Forecast unavailable"
                                    glyph: card.expanded ? "expand_less" : "expand_more"
                                    hint: "Hourly forecast"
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
                                Row {
                                    width: parent.width; spacing: 9
                                    Rectangle {
                                        width: 54; height: 54; radius: 8
                                        color: Colours.primaryContainer; clip: true
                                        ShellText { anchors.centerIn: parent; text: "album"; font.family: Design.symbolFontFamily; font.pixelSize: 31; color: Colours.primary }
                                        Image {
                                            anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                                            sourceSize: Qt.size(128,128); asynchronous: true
                                            source: desktop.media.artPath ? "file://" + desktop.media.artPath : ""
                                        }
                                    }
                                    Column {
                                        width: parent.width - 63; anchors.verticalCenter: parent.verticalCenter
                                        ShellText { width: parent.width; elide: Text.ElideRight; text: desktop.media.activePlayer ? desktop.media.displayTitle : "No active player"; color: Colours.onSurface; font.pixelSize: 16; font.weight: Font.DemiBold }
                                        ShellText { width: parent.width; elide: Text.ElideRight; text: desktop.media.displayArtist; color: Colours.onSurfaceVariant; visible: !!text }
                                    }
                                }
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
                        visible: desktop.editing
                        enabled: visible
                        hoverEnabled: visible
                        property int edges: 0
                        property point origin
                        property rect initial
                        function hit(x, y) {
                            return (x < 12 ? 1 : x > width - 12 ? 2 : 0)
                                | (y < 12 ? 4 : y > height - 12 ? 8 : 0);
                        }
                        readonly property int hoverEdges: pressed ? edges : hit(mouseX, mouseY)
                        cursorShape: !visible || (!containsMouse && !pressed) ? Qt.ArrowCursor
                            : hoverEdges === 5 || hoverEdges === 10 ? Qt.SizeFDiagCursor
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
                        glyph: "remove"; activationSound: "dismiss"; hint: "Remove " + slot.modelData.label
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
                        activationSound: "place"
                        glyph: modelData.glyph; text: modelData.label
                        enabled: !DesktopLayout.enabled(desktop.screen, modelData.id)
                        onClicked: desktop.addWidget(modelData.id)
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
