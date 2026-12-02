import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../dashboard"

Item {
    palette: AtlasPalette {}
    id: root
    property var dismissCallback: null
    property string query: ""
    readonly property string home: Quickshell.env("HOME")
    readonly property string picker: home + "/.config/hypr/scripts/wallpaper-picker.sh"
    signal searchRequested()
    property real stageHeight: 720
    property int hue: -1
    property var hues: ({})
    property bool scanning: false
    readonly property var swatches: ["#f15727", "#ffae22", "#efdc3d", "#46bb68", "#358fe9", "#9655d8", "#e86dae", "#a8a8ae"]
    readonly property var hueNames: ["Red", "Orange", "Yellow", "Green", "Blue", "Purple", "Pink", "Neutral"]
    onHueChanged: if (hue >= 0 && !hueProcess.started) { hueProcess.started = true; scanning = true; hueProcess.running = true; }
    Process {
        id: hueProcess
        property bool started: false
        command: [root.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", "--hues"]
        stdout: StdioCollector { onStreamFinished: { if (text.trim()) root.hues = JSON.parse(text); } }
        onExited: root.scanning = false
    }
    property var entries: []
    property var cachedThumbs: ({})
    readonly property var favorites: Prefs.getValue("wallpaper.favorites")
    readonly property bool gridMode: Prefs.getValue("wallpaper.grid")
    property bool favoritesOnly: false
    readonly property var filtered: entries.filter(e => e.toLowerCase().includes(query.trim().toLowerCase())
        && (hue < 0 || hues[e] === hue) && (!favoritesOnly || favorites.includes(e)))
    readonly property int count: filtered.length
    readonly property int columns: gridMode ? Math.max(1, Math.floor(grid.width / 150)) : Math.max(1, count)
    property int currentIndex: 0
    readonly property string selection: filtered[currentIndex] || ""
    property string activePath: ""
    property string previewPath: ""
    property url previewImage: ""
    onPreviewPathChanged: {
        previewImage = "";
        if (!previewPath) return;
        if (!previewPath.includes("/live/")) previewImage = fileUrl(pathFor(previewPath));
        else if (!posterProcess.running) posterProcess.startCurrent();
    }
    Process {
        id: posterProcess
        property string entry: ""
        function startCurrent() {
            entry = root.previewPath;
            command = [root.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", "--size", "1920", root.pathFor(entry)];
            running = true;
        }
        stdout: StdioCollector { id: rendered }
        onExited: code => {
            if (entry === root.previewPath) {
                if (code === 0) root.previewImage = rendered.text.trim();
            } else if (root.previewPath.includes("/live/")) startCurrent();
        }
    }
    property bool loaded: false
    property bool ready: false
    property bool committed: false
    readonly property bool posterOnly: AppLaunch.softwareRendering || Prefs.getValue("appearance.staticArtwork")
    readonly property real posterHeight: Math.min(stageHeight * 0.41, width * 0.42)
    implicitHeight: tools.height + 14 + (gridMode ? grid.height : posterHeight)
    function pathFor(entry) { return home + "/Pictures/Wallpapers/" + entry; }
    function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function star() {
        if (selection) Prefs.setValue("wallpaper.favorites", favorites.includes(selection)
            ? favorites.filter(e => e !== selection) : favorites.concat(selection));
    }
    function activate() {
        if (!selection || committed) return;
        committed = true;
        dwell.stop();
        previewPath = "";
        AppLaunch.execDetached([picker, "--set", selection]);
        if (dismissCallback) dismissCallback();
    }
    onFilteredChanged: currentIndex = Math.max(0, Math.min(currentIndex, count - 1))
    onSelectionChanged: dwell.restart()
    Process {
        command: [root.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", "--catalog"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.loaded = true;
                if (!text.trim()) return;
                const library = JSON.parse(text);
                root.cachedThumbs = library.thumbs;
                root.activePath = library.active;
                root.entries = library.entries;
                const i = root.filtered.indexOf(root.activePath);
                if (i >= 0) root.currentIndex = i;
                root.ready = true;
            }
        }
    }
    Timer {
        id: dwell
        interval: Motion.standardDuration
        onTriggered: if (root.ready && !root.committed) root.previewPath = root.selection === root.activePath ? "" : root.selection
    }
    // A temporary desktop layer can be discarded even while an image is decoding.
    // The wallpaper owner and its live player keep their original state until Enter.
    LazyLoader {
        active: !!root.previewPath && !root.committed
        PanelWindow {
            screen: root.QsWindow.window?.screen ?? null
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "atlas-wallpaper-preview"
            mask: Region {}
            color: "transparent"
            Image { anchors.fill: parent; asynchronous: true; sourceSize: Qt.size(width, height); fillMode: Image.PreserveAspectCrop; source: root.previewImage }
        }
    }
    Item {
        id: gallery
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.posterHeight
        visible: !root.gridMode
        clip: true
        readonly property real face: Math.min(width * 0.37, height * 1.56)
        readonly property real pitch: Math.max(38, Math.min(width * 0.098, height * 0.48))
        readonly property int flank: Math.ceil(width / (2 * pitch)) + 1
        readonly property int pool: 2 * flank + 1
        property int target: 0
        property real position: target
        Behavior on position { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.standardDuration; easing.type: Easing.OutCubic } }
        function align() {
            if (!root.count) { target = 0; return; }
            let step = root.currentIndex - (((target % root.count) + root.count) % root.count);
            if (step > root.count / 2) step -= root.count;
            if (step < -root.count / 2) step += root.count;
            target += step;
        }
        Connections { target: root; function onCurrentIndexChanged() { gallery.align(); } function onFilteredChanged() { Qt.callLater(gallery.align); } }
        Repeater {
            model: root.gridMode || !root.count ? 0 : gallery.pool
            delegate: Loader {
                id: slot
                required property int index
                readonly property int number: index + gallery.pool * Math.round((gallery.position - index) / gallery.pool)
                readonly property real offset: number - gallery.position
                readonly property real distance: Math.abs(offset)
                readonly property real selected: Math.max(0, 1 - distance)
                readonly property real growth: Math.min(distance, 1)
                readonly property int entryIndex: ((number % root.count) + root.count) % root.count
                active: number >= gallery.target - Math.floor(root.count / 2) && number < gallery.target + Math.ceil(root.count / 2)
                visible: active
                width: gallery.pitch - 5 + (gallery.face - gallery.pitch) * selected
                height: gallery.height * Math.max(0.60, 1 - distance * 0.073)
                x: gallery.width / 2 - width / 2 + offset * gallery.pitch + Math.sign(offset) * growth * (gallery.face - gallery.pitch) / 2
                y: (gallery.height - height) / 2
                z: 100 - distance
                sourceComponent: WallpaperTile {
                    pickerView: root
                    modelData: root.filtered[slot.entryIndex] || ""
                    index: slot.entryIndex
                    galleryTile: true
                }
            }
        }
        WheelHandler { onWheel: event => { if (root.count) root.currentIndex = (root.currentIndex + (event.angleDelta.y < 0 ? 1 : -1) + root.count) % root.count; } }
        DragHandler {
            id: swipe
            target: null
            property int startIndex: 0
            onActiveChanged: if (active) startIndex = root.currentIndex
            onActiveTranslationChanged: if (active && root.count) root.currentIndex = ((startIndex - Math.round(activeTranslation.x / gallery.pitch)) % root.count + root.count) % root.count
        }
    }
    GridView {
        id: grid
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.gridMode
        width: Math.min(parent.width - 24, 1100); height: Math.min(root.stageHeight * 0.55, 460); clip: true
        model: root.gridMode ? root.filtered : []
        currentIndex: root.currentIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        cellWidth: width / Math.max(1, root.columns); cellHeight: 116
        delegate: WallpaperTile {
            pickerView: root
            width: GridView.view.cellWidth; height: GridView.view.cellHeight }
    }
    Rectangle {
        id: tools
        anchors.horizontalCenter: parent.horizontalCenter
        width: buttons.width + 12; height: 42; radius: 11
        color: Qt.alpha(Colours.surface, 0.96)
        border.color: Qt.alpha(Colours.onSurface, 0.16)
        Row {
            id: buttons
            anchors.centerIn: parent
            spacing: 3
            component Tool: Rectangle {
                required property string glyph
                required property string label
                property bool selected: false
                signal invoked()
                width: root.width < 500 ? 23 : 30; height: 30; radius: 7
                color: selected ? Colours.primaryContainer : hover.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
                Accessible.role: Accessible.Button
                Accessible.name: label
                Accessible.onPressAction: invoked()
                ShellText { anchors.centerIn: parent; font.family: Design.symbolFontFamily; font.pixelSize: 18; color: Colours.onSurface; text: parent.glyph }
                HoverHandler { id: hover }
                ThemedToolTip { visible: hover.hovered; text: parent.label }
                TapHandler { onTapped: parent.invoked() }
            }
            Tool { glyph: root.gridMode ? "view_carousel" : "grid_view"; label: root.gridMode ? "Filmstrip" : "Grid"; onInvoked: Prefs.setValue("wallpaper.grid", !root.gridMode) }
            Tool { glyph: "favorite"; label: "Favorites only"; selected: root.favoritesOnly; onInvoked: root.favoritesOnly = !root.favoritesOnly }
            Tool { glyph: "star"; label: "Star selected wallpaper"; selected: root.favorites.includes(root.selection); onInvoked: root.star() }
            Repeater {
                model: root.swatches
                Rectangle {
                    required property string modelData
                    required property int index
                    width: root.width < 500 ? 17 : 26; height: width; radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData
                    border.width: root.hue === index ? 3 : 0; border.color: Colours.onSurface
                    Accessible.role: Accessible.Button; Accessible.name: root.hueNames[index]
                    Accessible.onPressAction: root.hue = root.hue === index ? -1 : index
                    TapHandler { onTapped: root.hue = root.hue === parent.index ? -1 : parent.index }
                    HoverHandler { id: tintHover }
                    ThemedToolTip { visible: tintHover.hovered; text: root.hueNames[parent.index] }
                }
            }
            Tool { glyph: "search"; label: "Search wallpapers"; onInvoked: root.searchRequested() }
            Tool { glyph: "check"; label: "Apply selected wallpaper"; onInvoked: root.activate() }
        }
    }
    ShellText { anchors.centerIn: parent; visible: !root.count; text: root.scanning ? "Finding colors…" : root.loaded ? "No matching wallpapers" : "Loading wallpapers…"; color: Colours.onSurface; style: Text.Outline; styleColor: Colours.surface }
}
