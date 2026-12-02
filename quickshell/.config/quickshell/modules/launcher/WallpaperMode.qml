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
    property var entries: []
    property var cachedThumbs: ({})
    readonly property var favorites: Prefs.getValue("wallpaper.favorites")
    readonly property bool gridMode: Prefs.getValue("wallpaper.grid")
    property bool favoritesOnly: false
    readonly property var filtered: entries.filter(e => e.toLowerCase().includes(query.trim().toLowerCase())
        && (!favoritesOnly || favorites.includes(e)))
    readonly property int count: filtered.length
    readonly property int columns: gridMode ? Math.max(1, Math.floor(width / 150)) : Math.max(1, count)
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
    implicitHeight: (gridMode ? 248 : gallery.implicitHeight) + tools.height + Design.spacingSm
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
    PickerCarousel {
        id: gallery
        visible: !root.gridMode
        model: root.gridMode ? [] : root.filtered
        onCurrentIndexChanged: if (moving && !root.gridMode) root.currentIndex = currentIndex
        Binding { target: gallery; property: "currentIndex"; value: root.currentIndex; when: !gallery.moving && !root.gridMode }
        delegate: WallpaperTile {
            pickerView: root

            galleryTile: true
            width: gallery.itemWidth
            height: gallery.implicitHeight
            scale: PathView.isCurrentItem ? 1 : 0.84
            opacity: PathView.onPath ? 1 : 0
            z: PathView.itemZ ?? 0
        }
        WheelHandler { onWheel: event => { if (root.count) root.currentIndex = (root.currentIndex + (event.angleDelta.y < 0 ? 1 : -1) + root.count) % root.count; } }
    }
    GridView {
        visible: root.gridMode
        width: parent.width; height: 248; clip: true
        model: root.gridMode ? root.filtered : []
        currentIndex: root.currentIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        cellWidth: width / Math.max(1, root.columns); cellHeight: 116
        delegate: WallpaperTile {
            pickerView: root
            width: GridView.view.cellWidth; height: GridView.view.cellHeight }
    }
    Row {
        id: tools
        anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
        AtlasButton { text: root.gridMode ? "Gallery" : "Grid"; onClicked: Prefs.setValue("wallpaper.grid", !root.gridMode) }
        AtlasButton { text: root.favoritesOnly ? "Show all" : "Favorites"; onClicked: root.favoritesOnly = !root.favoritesOnly }
        AtlasButton { text: root.favorites.includes(root.selection) ? "Unstar" : "Star"; enabled: !!root.selection; onClicked: root.star() }
        AtlasButton { text: "Apply"; enabled: !!root.selection; onClicked: root.activate() }
    }
    ShellText { anchors.centerIn: parent; visible: !root.count; text: root.loaded ? "No matching wallpapers" : "Loading wallpapers…"; color: Colours.onSurface }
}
