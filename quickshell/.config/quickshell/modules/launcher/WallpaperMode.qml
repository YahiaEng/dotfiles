import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

FocusScope {
    id: root
    required property bool dismissing
    signal dismissRequested()

    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-wallpaper-thumb"
    readonly property var favorites: Prefs.getValue("wallpaper.favorites")
    readonly property bool gridMode: Prefs.getValue("wallpaper.grid")
    readonly property bool posterOnly: AppLaunch.softwareRendering || !Motion.motionEnabled || Prefs.getValue("appearance.staticArtwork")
    readonly property string activePath: WallpaperLibrary.activePath
    readonly property var entries: WallpaperLibrary.entries
    readonly property var library: favoritesOnly ? entries.filter(e => favorites.includes(e)) : entries
    readonly property var themeOptions: [{name: "All themes", value: ""}].concat(
        Array.from(new Set(entries.map(folder))).sort().map(key => ({name: folderName(key), value: key})))
    readonly property var hueNames: ["Red", "Orange", "Yellow", "Green", "Blue", "Purple", "Pink", "Neutral"]
    property var hues: ({})
    property bool scanning: false
    property int hue: -1
    property string query: ""
    property string themeFilter: ""
    property bool favoritesOnly: false
    property string lastAll: ""
    property string lastFavorite: ""
    readonly property bool hasFilter: !!(query || themeFilter || hue >= 0)
    readonly property var filtered: results(query, themeFilter, hue)
    readonly property int count: filtered.length
    property int currentIndex: 0
    readonly property string selection: filtered[currentIndex] || ""
    property string settledSelection: ""
    property bool comparing: false
    property bool inspecting: false
    property bool searching: false
    property bool ready: false
    property string requestedPath: ""
    property string applyError: ""
    readonly property string status: WallpaperLibrary.busy ? "Applying wallpaper…" : applyError || WallpaperLibrary.catalogError
    readonly property bool canApply: !!selection && selection !== activePath && !comparing && !WallpaperLibrary.busy && !dismissing
    readonly property int columns: width < 560 ? 2 : width < 930 ? 3 : width < 1150 ? 4 : 5
    readonly property real filmWidth: Math.round(Math.min(456,
        width * (width < 551 ? .61 : width < 761 ? .45 : width < 1051 ? .35 : .33),
        height * (height < 540 ? .34 : height < 700 ? .42 : .48)))
    readonly property bool compact: width < 610 || height < 700
    readonly property bool hints: width >= 540

    function pathFor(entry) { return WallpaperLibrary.directory + "/" + entry; }
    function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function pretty(name) {
        return name.split(/[-_ ]+/).filter(Boolean).map(part => part.charAt(0).toUpperCase() + part.slice(1)).join(" ");
    }
    function title(entry) {
        const name = entry.split("/").pop().replace(/\.[^.]+$/, "");
        return pretty(name.replace(/^\d+[-_ ]+/, "")) || name;
    }
    // Use the original directory key for filtering, even when display names coincide.
    function folder(entry) { return entry.includes("/") ? entry.split("/")[0] : "."; }
    function folderName(name) {
        if (name === ".") return "Unsorted";
        return pretty(name).replace(/^Rosepine\b/, "Rosé Pine").replace(/^Tokyonight\b/, "Tokyo Night");
    }
    function collection(entry) { return folderName(folder(entry)); }
    function pickTheme(value) {
        const path = selection;
        themeFilter = value;
        align(path);
        keys.forceActiveFocus();
    }
    function results(text, category, color) {
        const term = text.trim().toLowerCase();
        return library.filter(e => (!category || folder(e) === category)
            && (color < 0 || hues[e] === color)
            && (!term || (e + " " + title(e) + " " + collection(e)).toLowerCase().includes(term)));
    }
    function loadHues() {
        if (scanning || Object.keys(hues).length) return;
        scanning = true;
        hueProcess.running = true;
    }
    Process {
        id: hueProcess
        command: [root.helper, "--hues"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.hues = JSON.parse(text) }
        onExited: root.scanning = false
    }

    // Only the settled selection may request a detailed still and its print colors.
    property var details: ({})
    readonly property var detailCache: WallpaperLibrary.printDetails
    onSelectionChanged: {
        applyError = "";
        settledSelection = "";
        details = detailCache[WallpaperLibrary.thumbnails[selection]] || ({});
        dwell.restart();
    }
    Timer {
        id: dwell
        interval: root.inspecting ? Motion.leafShort2Duration : Motion.standardSlowDuration
        onTriggered: {
            root.settledSelection = root.selection;
            if (!root.searching) info.load();
        }
    }
    Process {
        id: info
        property string entry
        property string identity
        function load() {
            if (running || root.searching || !root.settledSelection) return;
            const key = WallpaperLibrary.thumbnails[root.settledSelection];
            if (!key || root.detailCache[key]) return;
            identity = key;
            entry = root.settledSelection;
            command = [root.helper, "--details", root.pathFor(entry)];
            running = true;
        }
        stdout: StdioCollector { id: data }
        onExited: code => {
            if (!code && data.text.trim()) {
                root.detailCache[identity] = JSON.parse(data.text);
                if (entry === root.selection) root.details = root.detailCache[identity];
            }
            if (entry !== root.settledSelection) Qt.callLater(info.load);
        }
    }

    function wrap(n) { return count ? ((n % count) + count) % count : 0; }
    function shift(delta) {
        if (count < 2 || comparing || !delta) return;
        currentIndex = wrap(currentIndex + delta);
        if (deck.item) deck.item.move(delta);
        InterfaceSounds.play("tick");
    }
    function align(path) {
        currentIndex = Math.max(0, filtered.indexOf(path));
        if (deck.item) deck.item.align();
    }
    function startAtActive() {
        if (ready || !WallpaperLibrary.loaded) return;
        if (AppearanceStyle.paper && ["paper", "ink"].includes(folder(activePath)))
            themeFilter = folder(activePath);
        align(activePath);
        ready = true;
        dwell.restart();
    }
    onFilteredChanged: {
        currentIndex = Math.max(0, Math.min(currentIndex, count - 1));
        if (deck.item) deck.item.align();
    }
    function switchTab(only) {
        if (only === favoritesOnly) return;
        if (only) lastAll = selection;
        else lastFavorite = selection;
        favoritesOnly = only;
        align(only ? lastFavorite : lastAll);
    }
    function star() {
        if (selection) Prefs.setValue("wallpaper.favorites", favorites.includes(selection)
            ? favorites.filter(e => e !== selection) : favorites.concat(selection));
    }
    function inspect() {
        comparing = false;
        inspecting = !inspecting && !!selection;
    }
    function toggleGrid() {
        if (comparing) return;
        Prefs.setValue("wallpaper.grid", inspecting || !gridMode);
        inspecting = false;
    }
    function find(text) {
        searching = true;
        search.item.open(text);
    }
    function closeSearch() {
        searching = false;
        keys.forceActiveFocus();
        if (settledSelection) info.load();
    }
    function acceptSearch(path, term, category, color) {
        query = term;
        themeFilter = category;
        hue = color;
        align(path);
        closeSearch();
    }
    function back() {
        if (searching) closeSearch();
        else if (inspecting) inspect();
        else if (hasFilter) acceptSearch(selection, "", "", -1);
        else if (LauncherState.navStack.length) LauncherState.mode = LauncherState.modeMenu;
        else dismissRequested();
    }
    function applySelection() {
        if (!canApply || !WallpaperLibrary.apply(selection)) return;
        requestedPath = selection;
        applyError = "";
    }
    Component.onCompleted: {
        startAtActive();
        WallpaperLibrary.refresh();
    }
    Connections {
        target: WallpaperLibrary
        function onLoadedChanged() { root.startAtActive(); }
        function onPosterReady(key, uri) {
            if (uri && key === root.settledSelection) info.load();
        }
        function onApplyFinished(path, succeeded) {
            if (path !== root.requestedPath) return;
            root.requestedPath = "";
            if (!succeeded) {
                root.applyError = WallpaperLibrary.applyError;
                return;
            }
            InterfaceSounds.play("confirm");
            root.dismissRequested();
        }
    }

    onActiveFocusChanged: if (!activeFocus) comparing = false
    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (root.dismissing || event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) return;
            const stride = root.gridMode && !root.inspecting ? root.columns : 1;
            switch (event.key) {
            case Qt.Key_Escape:
            case Qt.Key_Backspace: root.back(); break;
            case Qt.Key_Left: root.shift(-1); break;
            case Qt.Key_Right: root.shift(1); break;
            case Qt.Key_Up: root.shift(-stride); break;
            case Qt.Key_Down: root.shift(stride); break;
            case Qt.Key_G: if (!event.isAutoRepeat) root.toggleGrid(); break;
            case Qt.Key_Space: if (!event.isAutoRepeat) root.inspect(); break;
            case Qt.Key_Return:
            case Qt.Key_Enter: if (!event.isAutoRepeat) root.applySelection(); break;
            default:
                if (root.inspecting) {
                    if (event.key === Qt.Key_B) root.comparing = true;
                    else return;
                } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) root.switchTab(!root.favoritesOnly);
                else if (event.key === Qt.Key_F) { if (!event.isAutoRepeat) root.star(); }
                else if (event.key === Qt.Key_Slash) root.find();
                else if (event.text && event.text >= " ") root.find(event.text);
                else return;
            }
            event.accepted = true;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_B && !event.isAutoRepeat) root.comparing = false;
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.back()
    }

    component Tray: Rectangle {
        color: Colours.surfaceContainer
        border.color: Qt.alpha(Colours.onSurface, .12)
        radius: 14
        FilmShadow {
            anchors.fill: parent
            extent: 20
            drop: 7
            opacity: .34
            z: -1
        }
        MouseArea { anchors.fill: parent }
    }
    Column {
        id: fan
        visible: !root.searching && !root.inspecting
        anchors.centerIn: parent
        spacing: Math.min(16, Math.round(root.height * .018))
        Tray {
            scale: Math.min(1, (root.width - 16) / width)
            width: tabs.width + 10
            height: tabs.height + 10
            anchors.horizontalCenter: parent.horizontalCenter
            Row {
                id: tabs
                anchors.centerIn: parent
                spacing: 4
                PressButton { text: "Wallpapers"; compact: root.compact; width: root.compact ? 108 : 118; prominent: !root.favoritesOnly; onClicked: root.switchTab(false) }
                PressButton { text: "Favorites"; compact: root.compact; width: root.compact ? 108 : 118; prominent: root.favoritesOnly; onClicked: root.switchTab(true) }
                FilmThemeFilter {
                    width: root.compact ? 168 : 186
                    height: root.compact ? 35 : 42
                    compact: root.compact
                    model: root.themeOptions
                    currentIndex: Math.max(0, root.themeOptions.findIndex(option => option.value === root.themeFilter))
                    onActivated: root.pickTheme(currentValue)
                }
            }
        }
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(root.width * .96, Math.max(300, root.filmWidth * 2.71))
            height: root.gridMode ? Math.min(454, root.height * .45) : Math.max(116, root.filmWidth * .923)
            Loader {
                id: deck
                anchors.centerIn: parent
                active: root.ready && root.width > 0 && root.height > 0 && !root.gridMode && root.count > 0 && !root.inspecting && !root.searching
                sourceComponent: FilmDeck { picker: root; frameWidth: root.filmWidth }
            }
            Tray {
                anchors.fill: parent
                visible: root.gridMode && root.count > 0
                GridView {
                    id: grid
                    anchors.fill: parent
                    anchors.margins: 6
                    model: root.gridMode && !root.inspecting && !root.searching ? root.filtered : []
                    cellWidth: width / root.columns
                    cellHeight: cellWidth * .65
                    clip: true
                    reuseItems: true
                    currentIndex: root.currentIndex
                    function reveal() { if (count) positionViewAtIndex(root.currentIndex, GridView.Contain); }
                    onCountChanged: Qt.callLater(reveal)
                    onCurrentIndexChanged: Qt.callLater(reveal)
                    onWidthChanged: Qt.callLater(reveal)
                    delegate: Item {
                        required property int index
                        required property string modelData
                        width: grid.cellWidth
                        height: grid.cellHeight
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: 7
                            color: index === root.currentIndex ? Colours.primary : tileHover.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
                            WallpaperTile {
                                anchors { fill: parent; margins: 4; bottomMargin: 26 }
                                entry: modelData
                                priority: index === root.currentIndex
                                picker: root
                            }
                            Text {
                                anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
                                width: parent.width - 14
                                font.family: "Inter"
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                text: root.title(modelData)
                                color: index === root.currentIndex ? Colours.onPrimary : Colours.onSurface
                            }
                            HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { if (index === root.currentIndex) root.inspect(); else root.currentIndex = index; } }
                        }
                    }
                }
            }
            Tray {
                anchors.centerIn: parent
                visible: !root.count
                width: blank.width + 36
                height: blank.height + 30
                Column {
                    id: blank
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: Colours.onSurface
                        text: !root.ready ? "Loading wallpapers…" : root.favoritesOnly && !root.library.length ? "No favorites yet" : "No matching wallpapers"
                    }
                    PressButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.favoritesOnly || root.hasFilter
                        text: root.hasFilter ? "Clear filters" : "Browse wallpapers"
                        onClicked: root.hasFilter ? root.acceptSearch("", "", "", -1) : root.switchTab(false)
                    }
                }
            }
        }
        Item { width: 1; height: footer.height }
    }

    Loader {
        anchors.fill: parent
        active: root.inspecting
        visible: !root.comparing
        sourceComponent: WallpaperTile { entry: root.selection; picker: root; detailed: true }
    }
    Image {
        anchors.fill: parent
        visible: root.comparing
        source: root.inspecting ? root.fileUrl(ThemeSnapshot.directory + "/current.jpg") : ""
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
    }
    Tray {
        id: footer
        visible: !root.searching
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(summary.width, buttons.width) + (root.compact ? 14 : 42)
        height: footerBody.height + (root.compact ? 14 : 24)
        scale: Math.min(1, (root.width - 16) / width)
        y: root.inspecting ? root.height - height - Math.min(100, root.height * .10)
            : (root.height + fan.height) / 2 - height
        Column {
            id: footerBody
            anchors.centerIn: parent
            spacing: 8
            Row {
                id: summary
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, root.width * .42, root.inspecting ? 435 : 262)
                    text: !root.selection ? "No results" : root.comparing ? "Before · " + root.title(root.activePath)
                        : root.title(root.selection) + (root.inspecting ? " · " + root.collection(root.selection) : "")
                    font.family: "Inter"
                    font.pixelSize: root.compact ? 17 : 21
                    font.weight: Font.Bold
                    color: Colours.onSurface
                    elide: Text.ElideRight
                }
                Text {
                    visible: !!text && root.width >= 700 && !root.comparing
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.gridMode && !root.inspecting && root.selection ? root.collection(root.selection) : root.details.size || ""
                    font.family: "IBM Plex Mono"
                    font.pixelSize: 13
                    color: Colours.onSurfaceVariant
                }
                Text {
                    visible: !!root.selection && root.activePath === root.selection && !root.comparing && root.width >= 540
                    anchors.verticalCenter: parent.verticalCenter
                    text: "✓ Active"
                    font.pixelSize: 13
                    color: Colours.onSurfaceVariant
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    visible: !root.inspecting && root.width > 760
                    Repeater {
                        model: root.details.colors || []
                        Rectangle {
                            required property string modelData
                            width: 16; height: 16; radius: 8
                            color: modelData
                            border.color: Qt.alpha(Colours.onSurface, .25)
                        }
                    }
                }
                PressButton {
                    visible: !root.inspecting
                    enabled: !!root.selection
                    compact: true
                    symbol: "star"
                    text: "Favorite"
                    prominent: root.favorites.includes(root.selection)
                    shortcutHint: root.hints ? "F" : ""
                    onClicked: root.star()
                }
                PressButton {
                    visible: !root.inspecting
                    compact: true
                    symbol: "search"
                    text: "Find and filter"
                    prominent: root.hasFilter
                    shortcutHint: root.hints ? "/" : ""
                    onClicked: root.find()
                }
            }
            Row {
                id: buttons
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.compact ? 5 : 8
                PressButton { compact: root.compact; enabled: root.count > 1 && !root.comparing; symbol: "arrow_back"; text: "Previous"; onClicked: root.shift(-1) }
                PressButton { compact: root.compact; enabled: root.count > 1 && !root.comparing; symbol: "arrow_forward"; text: "Next"; onClicked: root.shift(1) }
                PressButton {
                    compact: root.compact
                    visible: root.inspecting
                    enabled: true
                    text: root.hints ? "Hold to compare" : "Before"
                    shortcutHint: "B"
                    prominent: root.comparing
                    onPressedChanged: root.comparing = pressed
                }
                PressButton {
                    compact: root.compact
                    enabled: !!root.selection && !root.comparing
                    text: root.inspecting ? "Back" : "Preview"
                    shortcutHint: "Space"
                    prominent: !root.inspecting
                    onClicked: root.inspect()
                }
                PressButton {
                    compact: root.compact
                    enabled: !!root.selection && !root.comparing
                    text: root.gridMode && !root.inspecting ? "Film" : "Grid"
                    shortcutHint: "G"
                    onClicked: root.toggleGrid()
                }
                PressButton {
                    compact: root.compact
                    text: "Apply"
                    enabled: root.canApply
                    shortcutHint: root.hints ? "Enter" : ""
                    prominent: root.inspecting
                    onClicked: root.applySelection()
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !!text
                text: root.status
                width: Math.min(implicitWidth, buttons.width)
                elide: Text.ElideMiddle
                color: Colours.onSurface
            }
        }
    }
    Loader {
        id: search
        anchors.centerIn: parent
        active: root.searching
        sourceComponent: FilmSearch { picker: root }
    }
}
