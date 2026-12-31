import QtQuick
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: desktop
    required property var weather
    required property var media
    required property var resources
    property bool monitorVisible: false
    property string selection: ""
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
        { id: "monitor", label: "System monitor", glyph: "monitor_heart", x: .1, y: .3 },
        { id: "focus", label: "Focus timer", glyph: "timer", x: .5, y: .5 },
        { id: "brass-clock", label: "Brass clock", glyph: "watch", x: .2, y: .5 },
        { id: "brass-weather", label: "Brass weather", glyph: "partly_cloudy_day", x: .5, y: .5 },
        { id: "brass-focus", label: "Brass focus", glyph: "hourglass_top", x: .8, y: .5 },
        { id: "skyline", label: "Day–night skyline", glyph: "location_city", x: .7, y: .7 },
        { id: "train", label: "Pixel railway", glyph: "train", x: .4, y: .8 },
        { id: "rain", label: "Glyph rain", glyph: "terminal", x: .77, y: .32 },
        { id: "landscape", label: "Alpine print", glyph: "landscape", x: .5, y: .65 }
    ]
    readonly property bool grid: Prefs.getValue("desktop.grid")
    property bool manipulating: false
    readonly property bool weatherEnabled: DesktopLayout.enabled(screen, "weather") || DesktopLayout.enabled(screen, "brass-weather")
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: "atlas-desktop"
    WlrLayershell.layer: editing ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: editing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function addWidget(kind) {
        selection = kind;
        const index = catalog.findIndex(entry => entry.id === kind);
        const pending = slots.itemAt(index);
        if (!pending || pending.active) return;
        if (pending.saved.x !== undefined) {
            DesktopLayout.update(screen, kind, {enabled: true});
            return;
        }
        pending.placing = true;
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
            for (const candidateX of xs) for (const candidateY of ys) {
                const x = grid ? Math.round(candidateX / 24) * 24 : candidateX;
                const y = grid ? Math.round(candidateY / 24) * 24 : candidateY;
                if (x < 0 || y < 0 || x + tile.width > canvas.width || y + tile.height > canvas.height) continue;
                if (others.some(o => x < o.x + o.width + 8 && o.x < x + tile.width + 8
                        && y < o.y + o.height + 8 && o.y < y + tile.height + 8)) continue;
                const cost = (x - tile.x) ** 2 + (y - tile.y) ** 2;
                if (cost < distance) { best = {x, y}; distance = cost; }
            }
            const point = best || tile;
            DesktopLayout.update(screen, kind, {enabled: true,
                x: point.x / Math.max(1, canvas.width - tile.width),
                y: point.y / Math.max(1, canvas.height - tile.height)
            });
            pending.placing = false;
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
            acceptedButtons: desktop.editing ? Qt.LeftButton
                : desktopMenu.visible ? Qt.LeftButton | Qt.RightButton : Qt.RightButton
            onClicked: event => {
                if (desktop.editing) {
                    desktop.finish();
                    return;
                }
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
                readonly property bool brass: kind.startsWith("brass-")
                readonly property bool printFace: ["atlas", "rain", "terrain", "train", "skyline", "landscape"].includes(kind)
                readonly property bool animated: ["rain", "terrain", "train", "skyline"].includes(kind)
                property bool placing: false
                active: desktop.visible && (placing || DesktopLayout.enabled(desktop.screen, kind))
                readonly property var saved: DesktopLayout.state(desktop.screen, kind)
                readonly property string corner: Prefs.getValue("weather.corners")[DesktopLayout.identity(desktop.screen)] || "top-right"
                readonly property real fractionX: saved.x ?? (kind === "weather" ? Number(corner.endsWith("right")) : modelData.x)
                readonly property real fractionY: saved.y ?? (kind === "weather" ? Number(corner.startsWith("bottom")) : modelData.y)
                property var live: null
                width: live?.width ?? Math.min(canvas.width, saved.width || (saved.large || printFace ? 320 : 238))
                height: live?.height ?? Math.min(canvas.height, saved.height || item?.implicitHeight || 120)
                x: live?.x ?? Math.round(fractionX * (canvas.width - width))
                y: live?.y ?? Math.round(fractionY * (canvas.height - height))
                Binding {
                    target: desktop
                    property: "monitorVisible"
                    when: slot.kind === "monitor"
                    value: slot.active && (desktop.editing || !Compositor.coversDesktopCard(desktop.screen,
                        canvas.width, canvas.height, slot.x, slot.y, slot.width, slot.height))
                }
                sourceComponent: Rectangle {
                    id: card
                    property bool expanded: false
                    readonly property bool selected: desktop.editing && desktop.selection === slot.kind
                    clip: true
                    implicitHeight: slot.brass ? width * 368 / 300 : slot.animated ? 156 : content.implicitHeight + 16
                    color: "transparent"
                    border.width: selected ? 2 : desktop.editing ? 1 : 0
                    border.color: Qt.alpha(Colours.primary, .65)
                    readonly property bool animateArt: !Prefs.getValue("appearance.staticArtwork") && Motion.motionEnabled
                        && (desktop.editing || !Compositor.coversDesktopCard(desktop.screen, canvas.width, canvas.height,
                            slot.x, slot.y, slot.width, slot.height))
                    PixelFrame { anchors.fill: parent; visible: AppearanceStyle.pixel && !slot.brass; surface: Colours.surfaceContainerLow; light: card.selected ? Colours.primary : Colours.outline; z: -1 }
                    // Keep animated damage local to this widget in a placed layout.
                    // During editing the same scene follows the pointer inside the overlay.
                    Loader {
                        anchors.fill: parent
                        active: slot.animated && desktop.editing
                        sourceComponent: TerminalScene { kind: slot.kind; moving: card.animateArt }
                    }
                    LazyLoader {
                        active: slot.animated && !desktop.editing
                        PanelWindow {
                            screen: desktop.screen
                            WlrLayershell.namespace: "atlas-art-" + slot.kind
                            WlrLayershell.layer: WlrLayer.Bottom
                            anchors { left: true; top: true }
                            margins { left: Math.round(slot.x); top: Math.round(slot.y) }
                            implicitWidth: Math.max(1, slot.width)
                            implicitHeight: Math.max(1, slot.height)
                            exclusiveZone: 0
                            mask: Region {}
                            color: "transparent"
                            TerminalScene { anchors.fill: parent; kind: slot.kind; moving: card.animateArt }
                        }
                    }
                    Loader {
                        active: slot.brass
                        anchors.fill: parent
                        sourceComponent: BrassWidget {
                            kind: slot.kind
                            weather: desktop.weather
                            interactive: !desktop.editing
                        }
                    }
                    HoverHandler { enabled: !desktop.editing; cursorShape: Qt.ArrowCursor }
                    Flickable {
                        id: viewport
                        visible: !slot.animated && !slot.brass
                        anchors.fill: parent
                        anchors.margins: 8
                        contentWidth: width
                        contentHeight: Math.max(height, content.implicitHeight)
                        interactive: !desktop.editing && contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true
                        Column {
                            id: content
                            visible: !slot.animated && !slot.brass
                            width: viewport.width
                            y: Math.max(0, (viewport.height - implicitHeight) / 2)
                            spacing: 9
                            Loader {
                                width: parent.width
                                sourceComponent: {
                                    if (slot.brass) return null;
                                    switch (slot.kind) {
                                    case "clock": return clockBody;
                                    case "weather": return weatherBody;
                                    case "media": return musicBody;
                                    case "calendar": return calendarBody;
                                    case "uptime": return uptimeBody;
                                    case "focus": return focusBody;
                                    case "monitor": return monitorBody;
                                    case "skyline": case "rain": case "terrain": case "train": return null;
                                    case "atlas": case "landscape": return printBody;
                                    default: return artBody;
                                    }
                                }
                                Component {
                                    id: focusBody
                                    Column {
                                        ShellText {
                                            text: FocusSession.active ? FocusSession.display : "Focus"
                                            font.pixelSize: Math.min(42, parent.width / 6)
                                            color: Colours.primary
                                        }
                                        Row {
                                            SurfaceAction { text: !FocusSession.active ? "Start 25 min" : FocusSession.paused ? "Resume" : "Pause"; onClicked: FocusSession.active ? FocusSession.togglePause() : FocusSession.start(25 * 60000) }
                                            SurfaceAction { visible: FocusSession.active; text: "End"; onClicked: FocusSession.finish() }
                                        }
                                    }
                                }
                                Component {
                                    id: monitorBody
                                    Column {
                                        ShellText { font.pixelSize: Math.min(26, Math.max(16, parent.width / 14)); text: "CPU   " + (desktop.resources.cpuState === "populated" ? Math.round(desktop.resources.cpuFraction * 100) + "%" : "—"); color: Colours.primary }
                                        ShellText { font.pixelSize: Math.min(26, Math.max(16, parent.width / 14)); text: "Memory   " + (desktop.resources.memoryState === "populated" ? Math.round(desktop.resources.memoryFraction * 100) + "%" : "—"); color: Colours.secondary }
                                        Sparkline {
                                            visible: parent.width >= 240 && (!slot.saved.height || card.height >= 96)
                                            width: parent.width; height: 36
                                            values: desktop.resources.cpuHistory
                                            secondaryValues: desktop.resources.memoryHistory
                                        }
                                    }
                                }
                                Component { id: calendarBody; WidgetCalendar {} }
                                Component { id: uptimeBody; WidgetUptime {} }
                                Component { id: artBody; WidgetArt { implicitHeight: Math.max(48, (slot.live?.height || slot.saved.height || 160) - 16) } }
                                Component {
                                    id: printBody
                                    Column {
                                        spacing: 6
                                        Image {
                                            width: parent.width
                                            height: width * (slot.kind === "atlas" ? 230 / 480 : 210 / 480)
                                            source: Qt.resolvedUrl("../../assets/widgets/" + (slot.kind === "atlas" ? "atlas.svg" : "alpine.svg"))
                                            sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                                            layer.enabled: true
                                            layer.effect: MultiEffect { colorization: 1; colorizationColor: Colours.primary }
                                            fillMode: Image.PreserveAspectFit
                                        }

                                    }
                                }
                            }
                            Component {
                                id: clockBody
                                Column {
                                    SystemClock { id: clock; precision: SystemClock.Minutes }
                                    ShellText { text: Qt.formatTime(clock.date, Qt.locale().timeFormat(Locale.ShortFormat)); readout: true; font.weight: Font.Light; font.pixelSize: Math.max(24, Math.min(80, parent.width / 5.5, (slot.live?.height || slot.saved.height || 120) * .53)); color: Colours.primary }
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
                                            ShellText { anchors.centerIn: parent; symbol: "album"; font.pixelSize: 31; color: Colours.primary }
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
                        readonly property int hoverEdges: pressed ? edges : card.selected ? hit(mouseX, mouseY) : 0
                        cursorShape: !visible || (!containsMouse && !pressed) ? Qt.ArrowCursor
                            : hoverEdges === 5 || hoverEdges === 10 ? Qt.SizeFDiagCursor
                            : hoverEdges === 6 || hoverEdges === 9 ? Qt.SizeBDiagCursor
                            : hoverEdges & 3 ? Qt.SizeHorCursor : hoverEdges & 12 ? Qt.SizeVerCursor
                            : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        function clamp(v, min, max) { return Math.min(max, Math.max(min, v)); }
                        function settle(value, limit) {
                            return clamp(desktop.grid ? Math.round(value / 24) * 24 : Math.round(value), 0, limit);
                        }
                        onPressed: e => {
                            edges = card.selected ? hit(e.x, e.y) : 0;
                            desktop.selection = slot.kind;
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
                                x = clamp(x + dx, 0, canvas.width - initial.width);
                                y = clamp(y + dy, 0, canvas.height - initial.height);
                                slot.live = Qt.rect(x, y, initial.width, initial.height);
                            } else {
                                const minW = Math.min(168, canvas.width), minH = Math.min(84, canvas.height);
                                if (edges & 1) x = clamp(x + dx, 0, right - minW);
                                if (edges & 2) right = clamp(right + dx, x + minW, canvas.width);
                                if (edges & 4) y = clamp(y + dy, 0, bottom - minH);
                                if (edges & 8) bottom = clamp(bottom + dy, y + minH, canvas.height);
                                slot.live = Qt.rect(x, y, right - x, bottom - y);
                            }
                        }
                        onReleased: {
                            if (slot.live) {
                                let x = slot.x, y = slot.y, w = slot.width, h = slot.height;
                                if (!edges) {
                                    x = settle(x, canvas.width - w); y = settle(y, canvas.height - h);
                                } else {
                                    const right = x + w, bottom = y + h;
                                    if (edges & 1) { x = settle(x, Math.max(0,right - 168)); w = right - x; }
                                    if (edges & 4) { y = settle(y, Math.max(0,bottom - 84)); h = bottom - y; }
                                    if (edges & 2) w = Math.min(canvas.width-x, Math.max(168, settle(right,canvas.width) - x));
                                    if (edges & 8) h = Math.min(canvas.height-y, Math.max(84, settle(bottom,canvas.height) - y));
                                }
                                const patch = {x: x / Math.max(1, canvas.width - w), y: y / Math.max(1, canvas.height - h)};
                                if (edges) { patch.width = w; patch.height = h; }
                                DesktopLayout.update(desktop.screen, slot.kind, patch);
                                InterfaceSounds.play(edges ? "resize" : "place");
                            }
                            slot.live = null; desktop.manipulating = false;
                        }
                        onCanceled: { slot.live = null; desktop.manipulating = false; }
                    }
                    SurfaceAction {
                        visible: card.selected
                        anchors { top: parent.top; right: parent.right; margins: 13 }
                        glyph: "remove"; activationSound: "dismiss"; hint: "Remove " + slot.modelData.label
                        onClicked: DesktopLayout.update(desktop.screen, slot.kind, {enabled: false})
                    }
                    Repeater {
                        model: card.selected ? 8 : 0
                        Rectangle {
                            required property int index
                            width: 6; height: 6; radius: 2
                            color: Colours.primary
                            x: [0,.5,1,1,1,.5,0,0][index] * (card.width - width)
                            y: [0,0,0,.5,1,1,1,.5][index] * (card.height - height)
                        }
                    }
                }
            }
        }

        Column {
            id: editorTools
            property bool libraryOpen: false
            visible: desktop.editing && !desktop.manipulating
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            spacing: 6
            Rectangle {
                visible: editorTools.libraryOpen
                width: Math.min(canvas.width - 20, 570)
                height: choices.implicitHeight + 16
                radius: 12; color: Colours.surfaceContainerHigh
                Flow {
                    id: choices
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    spacing: 4
                    Repeater {
                        model: desktop.catalog
                        SurfaceAction {
                            required property var modelData
                            glyph: modelData.glyph; text: modelData.label; activationSound: "place"
                            enabled: !DesktopLayout.enabled(desktop.screen, modelData.id)
                            onClicked: desktop.addWidget(modelData.id)
                        }
                    }
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: commands.implicitWidth + 16; height: commands.implicitHeight + 12
                radius: 14; color: Colours.surfaceContainerHigh
                Row {
                    id: commands
                    anchors.centerIn: parent; spacing: 6
                    SurfaceAction { glyph: "add"; text: "Widgets"; checked: editorTools.libraryOpen; onClicked: editorTools.libraryOpen = !editorTools.libraryOpen }
                    Rectangle { width: 1; height: 22; anchors.verticalCenter: parent.verticalCenter; color: Colours.outlineVariant }
                    Switch {
                        id: gridSwitch
                        text: "Snap to grid"; palette: AtlasPalette {}
                        contentItem: ShellText {
                            leftPadding: gridSwitch.indicator.width + 7
                            verticalAlignment: Text.AlignVCenter
                            text: gridSwitch.text; color: Colours.onSurface
                        }
                        checked: desktop.grid
                        onToggled: Prefs.setValue("desktop.grid", checked)
                    }
                    SurfaceAction { glyph: "restart_alt"; hint: "Reset this display"; onClicked: DesktopLayout.reset(desktop.screen) }
                    SurfaceAction { text: "Done"; emphasized: true; onClicked: desktop.finish() }
                }
            }
        }
    }
}
