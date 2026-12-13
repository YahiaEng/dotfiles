// modules/settings/pages/WallpaperPage.qml — page index 1 (originally
// quick-260821-6z1 Task 14, D-08/PD-06).
//
// THE BROWSE-EVERYTHING SURFACE. Rebuilt on Caelestia's WallpaperSelect
// structure in 260826-pk2: theme folders collapse to one tile each and drill
// into WallpaperCategoryPage, and Browse opens the desktop file chooser
// for an image from anywhere. The FAST picker is a different surface —
// the launcher carousel (modules/launcher/WallpaperMode.qml, 260826-wl3),
// which is what Super+W and Style > Wallpaper open.
//
// The tile grid is an EAGER Grid, not the virtualising GridView this page
// originally used. That reversal is deliberate and is explained at the grid
// itself: the collapsing category model made the set small and bounded, and
// eager children are what make the tiles keyboard-reachable.
//
// Task 11's Motion section and the theme-scope InfoRow are unchanged.
//
// The catalog and apply state are shared with the launcher by WallpaperLibrary.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../common"
import "../../"
import "../../dashboard"

PageBase {
    id: root

    title: "Wallpaper"

    SettingsSection {
        id: wallpaperSection
        title: "Wallpaper"
        icon: "wallpaper"

        readonly property string wallpaperDir: WallpaperLibrary.directory
        readonly property var entries: WallpaperLibrary.entries.map(relpath => ({
            relpath: relpath,
            thumbnail: WallpaperLibrary.thumbnails[relpath] || "",
            displayName: relpath.split("/").pop(),
            isLive: relpath.includes("/live/")
        }))
        readonly property string activeRelpath: WallpaperLibrary.activePath

        // ── Categories (quick task 260826-pk2) — replaces the old
        //    "Filter by folder" SelectRow with Caelestia's own collapsing
        //    model (WallpaperSelect.qml). Their rule is "is this file's
        //    parent directory the wallpapers ROOT?": loose files get their
        //    own tile, anything inside a subdirectory collapses to ONE tile
        //    per subdirectory that drills into a category page. Our
        //    per-theme folders ARE that structure already — `relpath` is
        //    `<theme>/<name>` and wallpaper-picker.sh:506 uses the same
        //    folder-name == theme-name identity — so this is their design
        //    applied unchanged, not an adaptation.
        //
        //    A live entry is `<theme>/live/<name>`, so its category is still
        //    the FIRST segment; `live/` is an implementation detail of the
        //    theme folder, never a category of its own.
        readonly property var categories: {
            var seen = ({});
            var out = [];
            for (var i = 0; i < wallpaperSection.entries.length; i++) {
                var e = wallpaperSection.entries[i];
                var parts = String(e.relpath).split("/");
                if (parts.length < 2)
                    continue;
                var cat = parts[0];
                if (!seen[cat]) {
                    seen[cat] = { name: cat, count: 0, cover: e };
                    out.push(seen[cat]);
                }
                seen[cat].count += 1;
                // Cover is the alphabetically first entry, matching
                // Caelestia's `localeCompare` pick — a stable cover rather
                // than whichever file the lister happened to emit first.
                if (String(e.relpath).localeCompare(String(seen[cat].cover.relpath)) < 0)
                    seen[cat].cover = e;
            }
            out.sort(function (x, y) {
                return x.name.localeCompare(y.name);
            });
            return out;
        }

        // Entries sitting directly in the wallpapers root, which get their
        // own tile rather than a category. Empty on this host today; kept
        // because the layout must not assume every wallpaper is foldered.
        readonly property var looseEntries: {
            var out = [];
            for (var i = 0; i < wallpaperSection.entries.length; i++)
                if (String(wallpaperSection.entries[i].relpath).indexOf("/") === -1)
                    out.push(wallpaperSection.entries[i]);
            return out;
        }

        readonly property var tileModel: {
            var out = [];
            for (var i = 0; i < wallpaperSection.categories.length; i++) {
                var c = wallpaperSection.categories[i];
                out.push({
                    kind: "category",
                    name: c.name,
                    relpath: c.cover.relpath,
                    isLive: c.cover.isLive,
                    thumbnail: c.cover.thumbnail,
                    count: c.count
                });
            }
            for (var j = 0; j < wallpaperSection.looseEntries.length; j++) {
                var e = wallpaperSection.looseEntries[j];
                out.push({
                    kind: "wallpaper",
                    name: e.displayName,
                    relpath: e.relpath,
                    isLive: e.isLive,
                    thumbnail: e.thumbnail,
                    count: 0
                });
            }
            return out;
        }

        // The frame the wallpaper pipeline already extracts for a live entry
        // (theme_engine_wallpaper_frame_path). Used as the poster under a
        // video tile so it is never a blank rectangle before playback.
        function posterFor(relpath) {
            return Quickshell.env("HOME") + "/.local/state/theme/wallpaper-frames/" + String(relpath).replace("/live/", "/") + ".png";
        }

        function absPathFor(relpath) {
            return wallpaperSection.wallpaperDir + "/" + relpath;
        }

        Component.onCompleted: WallpaperLibrary.refresh()
        onVisibleChanged: if (visible) WallpaperLibrary.refresh()
        onTileModelChanged: root.sState.focusRowsInvalidated()

        ShellText {
            width: parent.width
            text: WallpaperLibrary.busy ? "Applying wallpaper…"
                : WallpaperLibrary.applyError || WallpaperLibrary.catalogError
            visible: !!text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.pixelSize: Design.settingsFontSub
            color: WallpaperLibrary.busy ? Colours.onSurface : Colours.error
        }

        // ── Browse / Random (Caelestia WallpaperSelect.qml's ButtonRow) ──
        //    Browse is the "pick any wallpaper, from anywhere" override the
        //    per-theme folders cannot express.
        Row {
            width: parent.width
            spacing: Design.spacingSm

            Item {
                width: (parent.width - Design.spacingSm) / 2
                height: 48

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Colours.primary
                    opacity: browseHover.containsMouse ? 0.9 : 1

                    Behavior on opacity {
                        enabled: Motion.motionEnabled
                        NumberAnimation {
                            duration: Motion.colourDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.colourEasing
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: Design.spacingSm

                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: 20
                            color: Colours.onPrimary
                            symbol: "photo_library"
                        }
                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Browse"
                            color: Colours.onPrimary
                            font.pixelSize: Design.settingsFontSub
                            font.weight: Design.weightEmphasis
                        }
                    }

                    MouseArea {
                        id: browseHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: browsePicker.open()
                    }
                }
            }

            Item {
                width: (parent.width - Design.spacingSm) / 2
                height: 48

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Colours.primaryContainer
                    opacity: randomHover.containsMouse ? 0.9 : 1

                    Behavior on opacity {
                        enabled: Motion.motionEnabled
                        NumberAnimation {
                            duration: Motion.colourDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.colourEasing
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: Design.spacingSm

                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: 20
                            color: Colours.onSurface
                            symbol: "shuffle"
                        }
                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Random"
                            color: Colours.onSurface
                            font.pixelSize: Design.settingsFontSub
                            font.weight: Design.weightEmphasis
                        }
                    }

                    MouseArea {
                        id: randomHover
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: wallpaperSection.entries.length > 0 && !WallpaperLibrary.busy
                        onClicked: {
                            // Random over the WHOLE library, categories
                            // included — the button means "surprise me", not
                            // "surprise me within this folder".
                            var n = wallpaperSection.entries.length;
                            if (n > 0)
                                WallpaperLibrary.apply(wallpaperSection.entries[Math.floor(Math.random() * n)].relpath);
                        }
                    }
                }
            }
        }

        SettingsFileChooser {
            id: browsePicker

            settingsState: root.sState

            title: "Select a wallpaper"
            filterLabel: "Image files"
            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.bmp", "*.avif"]
            startPath: wallpaperSection.wallpaperDir

            // --set learned absolute paths in this same task, so Browse can
            // apply an image from anywhere. The script folds a path that is
            // actually inside the wallpapers root back to its relpath, so
            // an in-library pick keeps its theme recording and live handling
            // — no need to pre-classify the path here.
            onAccepted: path => WallpaperLibrary.apply(String(path))
        }

        ShellText {
            width: parent.width
            visible: wallpaperSection.tileModel.length > 0
            topPadding: Design.spacingSm
            text: "Local wallpapers"
            color: Colours.onSurface
            font.pixelSize: Design.settingsFontRow
            font.weight: Design.weightEmphasis
        }

        // ── The tile grid ────────────────────────────────────────────────
        //    An EAGER Grid, deliberately, reversing this page's earlier
        //    GridView. The old comment's reason for virtualising was ~90
        //    wallpaper entries; the collapsing category model replaced that
        //    with one tile per theme folder (16 here) plus any loose files,
        //    so the eager cost is bounded and small. In exchange the tiles
        //    are real, permanent children, which is what makes them
        //    keyboard-reachable: Pages.qml collects focusable stops by
        //    walking `children`, and a virtualising view creates delegates
        //    lazily, so the focus set would change size as the user scrolls.
        Grid {
            id: grid

            width: parent.width
            columns: 4
            spacing: Design.spacingSm

            readonly property int tileWidth: Math.floor((width - spacing * (columns - 1)) / columns)

            Repeater {
                model: wallpaperSection.tileModel

                delegate: WallpaperTile {
                    id: tile

                    required property var modelData
                    required property int index

                    width: grid.tileWidth

                    thumbnail: tile.modelData.thumbnail
                    source: wallpaperSection.absPathFor(tile.modelData.relpath)
                    poster: wallpaperSection.posterFor(tile.modelData.relpath)
                    caption: tile.modelData.kind === "category" ? (tile.modelData.name.charAt(0).toUpperCase() + tile.modelData.name.slice(1)) : tile.modelData.name
                    live: tile.modelData.isLive
                    stackCount: tile.modelData.count
                    active: tile.modelData.kind === "wallpaper" && wallpaperSection.activeRelpath === tile.modelData.relpath

                    // Live playback gate, now that there is no GridView
                    // viewport to test against: ask the page's own Flickable
                    // whether this tile is on screen. Same intent as before —
                    // only visible tiles decode video.
                    playing: inViewport
                    inViewport: {
                        const f = root.flickable;
                        if (!f)
                            return false;
                        const pos = tile.mapToItem(f.contentItem, 0, 0);
                        return pos.y + tile.height > f.contentY && pos.y < f.contentY + f.height;
                    }

                    onClicked: {
                        if (tile.modelData.kind === "category") {
                            root.sState.selectedWallpaperCategory = tile.modelData.name;
                            root.sState.openSubPage(1);
                        } else if (!WallpaperLibrary.busy) {
                            WallpaperLibrary.apply(tile.modelData.relpath);
                        }
                    }
                }
            }
        }

        // Empty state, same shape as Caelestia's `hide_image` panel.
        Rectangle {
            width: parent.width
            visible: WallpaperLibrary.loaded && wallpaperSection.tileModel.length === 0
            height: visible ? 160 : 0
            radius: 28
            color: Colours.surfaceVariant

            Column {
                anchors.centerIn: parent
                spacing: Design.spacingXs

                ShellText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: 44
                    color: Colours.outline
                    symbol: "hide_image"
                }
                ShellText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No local wallpapers found"
                    color: Colours.outline
                    font.pixelSize: Design.settingsFontRow
                }
            }
        }

        InfoRow {
            label: "The wallpaper drives dynamic theming"
            subtext: "Material You uses your wallpaper colors."
            helpText: "Changing wallpaper in Material You mode regenerates the palette for the desktop and themed apps."
        }
    }

    // ── Wallpaper motion (Task 11) — wallpaper-visibility.sh's own
    //    `status` is two-shaped: "stopped" or "playing:<selection>".
    //    Parsed on the colon, never string-compared whole, and the
    //    selection rides as subtext. `main()` takes an flock before
    //    doing anything (same discipline as bar-visibility.sh), so
    //    status is polled only while this page is mounted. ───────────────
    SettingsSection {
        id: motionSection
        title: "Motion"
        icon: "wallpaper"

        property string statusValue: "stopped"
        property string playingSelection: ""

        function refreshStatus() {
            motionStatusProc.running = true;
        }

        Process {
            id: motionStatusProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/wallpaper-visibility.sh", "status"]
            stdout: StdioCollector { id: motionStatusCollector }
            onExited: (code, status) => {
                if (code === 0) {
                    var v = motionStatusCollector.text.trim();
                    if (v.length > 0) {
                        var idx = v.indexOf(":");
                        if (idx >= 0) {
                            motionSection.statusValue = v.slice(0, idx);
                            motionSection.playingSelection = v.slice(idx + 1);
                        } else {
                            motionSection.statusValue = v;
                            motionSection.playingSelection = "";
                        }
                    }
                }
            }
        }

        Process {
            id: motionToggleProc
            running: false
            onExited: (code, status) => motionSection.refreshStatus()
        }

        Timer {
            id: motionStatusPoll
            interval: 3000
            repeat: true
            onTriggered: motionSection.refreshStatus()
        }
        Component.onCompleted: {
            motionSection.refreshStatus();
            motionStatusPoll.start();
        }
        Component.onDestruction: motionStatusPoll.stop()

        ToggleRow {
            label: "Wallpaper motion"
            subtext: motionSection.statusValue === "playing"
                ? ("Playing: " + motionSection.playingSelection)
                : "Stopped"
            checked: motionSection.statusValue === "playing"
            onToggled: (value) => {
                motionToggleProc.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/wallpaper-visibility.sh", "motion", value ? "show" : "hide"];
                motionToggleProc.running = true;
            }
        }
    }
}
