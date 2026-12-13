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
    signal searchRequested()
    signal filterChosen()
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
    readonly property var entries: WallpaperLibrary.entries
    readonly property var cachedThumbs: WallpaperLibrary.thumbnails
    readonly property var favorites: Prefs.getValue("wallpaper.favorites")
    readonly property bool gridMode: Prefs.getValue("wallpaper.grid")
    property string themeFilter: ""
    function themeOf(entry) {
        return entry.includes("/") ? entry.split("/")[0] : "";
    }
    function themeLabel(theme) {
        return theme.split(/[-_ ]+/).map(part => part.charAt(0).toUpperCase() + part.slice(1)).join(" ");
    }
    readonly property var themeOptions: [{name: "All themes", value: ""}].concat(
        Array.from(new Set(entries.map(themeOf).filter(Boolean))).sort().map(key => ({name: themeLabel(key), value: key})))
    property bool favoritesOnly: false
    readonly property var filtered: entries.filter(e => e.toLowerCase().includes(query.trim().toLowerCase())
        && (!themeFilter || themeOf(e) === themeFilter) && (hue < 0 || hues[e] === hue) && (!favoritesOnly || favorites.includes(e)))
    readonly property int count: filtered.length
    readonly property int columns: gridMode ? Math.max(1, Math.floor(grid.width / 150)) : Math.max(1, count)
    property int currentIndex: 0
    readonly property string selection: filtered[currentIndex] || ""
    readonly property string activePath: WallpaperLibrary.activePath
    property string settledSelection: ""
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
    property bool ready: false
    property bool committed: false
    property string requestedPath: ""
    property string applyError: ""
    readonly property string status: WallpaperLibrary.busy ? "Applying wallpaper…"
        : applyError || WallpaperLibrary.catalogError
    readonly property bool posterOnly: AppLaunch.softwareRendering || Prefs.getValue("appearance.staticArtwork")
    readonly property real posterHeight: Math.min(stageHeight * 0.41, width * 0.42)
    readonly property real posterWidth: Math.min(width * 0.37, posterHeight * 1.56)
    implicitHeight: themeRow.height + 8 + tools.height + statusCard.height + 14 + (gridMode ? grid.height : posterHeight)
    function pathFor(entry) { return WallpaperLibrary.directory + "/" + entry; }
    function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function star() {
        if (selection) Prefs.setValue("wallpaper.favorites", favorites.includes(selection)
            ? favorites.filter(e => e !== selection) : favorites.concat(selection));
    }
    function activate() {
        if (committed || !WallpaperLibrary.apply(selection)) return;
        requestedPath = selection;
        applyError = "";
    }
    onCurrentIndexChanged: if (ready && count) InterfaceSounds.play("tick")
    onFilteredChanged: currentIndex = Math.max(0, Math.min(currentIndex, filtered.length - 1))
    onSelectionChanged: {
        settledSelection = "";
        dwell.restart();
    }
    function startAtActive() {
        if (ready || !WallpaperLibrary.loaded) return;
        const activeTheme = themeOf(activePath);
        if (AppearanceStyle.paper && (activeTheme === "paper" || activeTheme === "ink"))
            themeFilter = activeTheme;
        currentIndex = Math.max(0, filtered.indexOf(activePath));
        gallery.align();
        ready = true;
    }
    Component.onCompleted: {
        startAtActive();
        WallpaperLibrary.refresh();
    }
    Connections {
        target: WallpaperLibrary
        function onLoadedChanged() { root.startAtActive(); }
        function onApplyFinished(path, succeeded) {
            if (path !== root.requestedPath) return;
            root.requestedPath = "";
            if (!succeeded) {
                root.applyError = WallpaperLibrary.applyError;
                return;
            }
            root.committed = true;
            dwell.stop();
            root.previewPath = "";
            InterfaceSounds.play("confirm");
            if (root.dismissCallback) root.dismissCallback();
        }
    }
    Timer {
        id: dwell
        interval: Motion.standardDuration
        onTriggered: {
            if (!root.ready || root.committed || WallpaperLibrary.busy) return;
            root.settledSelection = root.selection;
            root.previewPath = root.selection === root.activePath ? "" : root.selection;
        }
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
        visible: root.ready && !root.gridMode
        clip: true
        readonly property real face: root.posterWidth
        readonly property real pitch: Math.max(38, Math.min(width * 0.098, height * 0.48))
        readonly property int flank: Math.ceil(width / (2 * pitch)) + 1
        readonly property int pool: 2 * flank + 1
        property int target: 0
        property real position: target
        Behavior on position { enabled: root.ready && Motion.motionEnabled; NumberAnimation { duration: Motion.standardDuration; easing.type: Easing.OutCubic } }
        function align() {
            if (!root.count) { target = 0; return; }
            let step = root.currentIndex - (((target % root.count) + root.count) % root.count);
            if (step > root.count / 2) step -= root.count;
            if (step < -root.count / 2) step += root.count;
            target += step;
        }
        Connections { target: root; function onCurrentIndexChanged() { gallery.align(); } function onFilteredChanged() { Qt.callLater(gallery.align); } }
        Repeater {
            model: !root.ready || root.gridMode || !root.count ? 0 : gallery.pool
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
        property bool positioned: false
        function schedulePosition() {
            positioned = false;
            Qt.callLater(positionSelection);
        }
        function positionSelection() {
            if (!root.gridMode || !root.ready) return;
            forceLayout();
            if (root.count) positionViewAtIndex(root.currentIndex, GridView.Contain);
            positioned = true;
        }
        onModelChanged: schedulePosition()
        onWidthChanged: schedulePosition()
        Connections {
            target: root
            function onReadyChanged() { grid.schedulePosition(); }
        }
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.ready && root.gridMode
        opacity: positioned ? 1 : 0
        width: Math.min(parent.width - 24, 1100); height: Math.min(root.stageHeight * 0.55, 460); clip: true
        model: root.gridMode ? root.filtered : []
        currentIndex: root.currentIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        cellWidth: width / Math.max(1, root.columns); cellHeight: 116
        delegate: WallpaperTile {
            pickerView: root
            width: GridView.view.cellWidth; height: GridView.view.cellHeight }
    }
    Row {
        id: themeRow
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 7
        AudioRoutePicker {
            width: Math.min(178, root.width * 0.43)
            fieldLabel: "Filter wallpapers by theme"
            model: root.themeOptions
            textRole: "name"
            valueRole: "value"
            currentIndex: Math.max(0, root.themeOptions.findIndex(option => option.value === root.themeFilter))
            onActivated: {
                root.themeFilter = currentValue;
                root.currentIndex = Math.max(0, root.filtered.indexOf(root.activePath));
                root.filterChosen();
            }
        }
        Rectangle {
            visible: !!root.selection && (!AppearanceStyle.paper || !root.themeFilter)
            width: Math.min(245, root.width * 0.48, selectedTheme.implicitWidth + 24)
            height: 35
            radius: AppearanceStyle.controlRadius(7)
            color: Qt.alpha(Colours.surface, 0.96)
            ShellText {
                id: selectedTheme
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - 16)
                elide: Text.ElideRight
                color: Colours.onSurface
                font.pixelSize: 14
                text: "Theme · " + (root.themeLabel(root.themeOf(root.selection)) || "Unsorted")
            }
        }
    }
    Rectangle {
        id: tools
        anchors.top: themeRow.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: buttons.width + 12; height: 42; radius: AppearanceStyle.controlRadius(11)
        color: Qt.alpha(Colours.surface, 0.96)
        border.color: Qt.alpha(Colours.onSurface, 0.16)
        PaperFrame { anchors.fill: parent; visible: AppearanceStyle.paper }
        Row {
            id: buttons
            anchors.centerIn: parent
            spacing: 3
            readonly property int buttonWidth: root.width < 500 ? 23 : 30
            WallpaperToolButton {
                width: buttons.buttonWidth
                glyph: root.gridMode ? "view_carousel" : "grid_view"
                label: root.gridMode ? "Filmstrip" : "Grid"
                onInvoked: Prefs.setValue("wallpaper.grid", !root.gridMode)
            }
            WallpaperToolButton {
                width: buttons.buttonWidth
                glyph: "favorite"
                label: "Favorites only"
                selected: root.favoritesOnly
                onInvoked: root.favoritesOnly = !root.favoritesOnly
            }
            WallpaperToolButton {
                width: buttons.buttonWidth
                glyph: "star"
                label: "Star selected wallpaper"
                selected: root.favorites.includes(root.selection)
                onInvoked: root.star()
            }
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
            WallpaperToolButton {
                width: buttons.buttonWidth
                glyph: "search"
                label: "Search wallpapers"
                onInvoked: root.searchRequested()
            }
            WallpaperToolButton {
                width: buttons.buttonWidth
                glyph: "check"
                label: "Apply selected wallpaper"
                onInvoked: root.activate()
            }
        }
    }
    Rectangle {
        id: statusCard
        anchors.top: tools.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, Math.min(parent.width - 24, 520))
        height: root.status ? statusText.implicitHeight + 12 : 0
        visible: !!root.status
        radius: AppearanceStyle.controlRadius(7)
        color: WallpaperLibrary.busy ? Colours.surfaceContainerHigh : Colours.errorContainer

        ShellText {
            id: statusText
            anchors.centerIn: parent
            width: Math.max(0, parent.width - 20)
            text: root.status
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: WallpaperLibrary.busy ? Colours.onSurface : Colours.onErrorContainer
        }
    }
    ShellText { anchors.centerIn: parent; visible: !root.count && !root.status; text: root.scanning ? "Finding colors…" : WallpaperLibrary.loaded ? "No matching wallpapers" : "Loading wallpapers…"; color: Colours.onSurface; style: Text.Outline; styleColor: Colours.surface }
}
