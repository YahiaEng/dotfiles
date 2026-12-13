// modules/settings/pages/WallpaperCategoryPage.qml — one theme folder's
// wallpapers (quick task 260826-pk2).
//
// Ported from caelestia-dots/shell @ 1d0e5a5
// (modules/nexus/pages/wallandstyle/WallpaperCategory.qml), vendored at
// .planning/notes/caelestia-filepicker/WallpaperCategory.qml. Reached by
// tapping a category tile on WallpaperPage, which sets
// `sState.selectedWallpaperCategory` and calls `openSubPage(1)`.
//
// The Settings pages and launcher share WallpaperLibrary.
//
// NO ROW PRIMITIVES BY DESIGN: this page is a grid, so it declares zero
// rows and therefore has zero RowIndex entries. settings-index-check CHECK A
// compares those two counts, so 0 == 0 passes; it is not an omission.
import QtQuick
import Quickshell
import ".."
import "../common"
import "../../"
import "../../dashboard"

PageBase {
    id: root

    // Capitalised the same way Caelestia titles theirs.
    title: {
        const c = String(root.sState.selectedWallpaperCategory || "");
        return c.length > 0 ? c.charAt(0).toUpperCase() + c.slice(1) : "Wallpapers";
    }
    isSubPage: true

    readonly property var categoryEntries: WallpaperLibrary.entries
        .filter(path => path.split("/")[0] === root.sState.selectedWallpaperCategory)
        .sort((a, b) => a.localeCompare(b))

    onVisibleChanged: if (visible) WallpaperLibrary.refresh()

    // Same late-delegate problem as the root page, though this page's data
    // arrives via sState rather than its own Process.
    onCategoryEntriesChanged: root.sState.focusRowsInvalidated()

    function posterFor(relpath) {
        return Quickshell.env("HOME") + "/.local/state/theme/wallpaper-frames/" + String(relpath).replace("/live/", "/") + ".png";
    }

    SettingsSection {
        title: root.title
        icon: "wallpaper"

        ShellText {
            width: parent.width
            text: WallpaperLibrary.busy ? "Applying wallpaper…" : WallpaperLibrary.applyError
            visible: !!text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.pixelSize: Design.settingsFontSub
            color: WallpaperLibrary.busy ? Colours.onSurface : Colours.error
        }

        // Eager Grid for the same reason as the root page's — a single
        // theme folder is a bounded set (18 at most here) and real children
        // are what make the tiles keyboard-reachable.
        Grid {
            id: grid

            width: parent.width
            columns: 4
            spacing: Design.spacingSm

            readonly property int tileWidth: Math.floor((width - spacing * (columns - 1)) / columns)

            Repeater {
                model: root.categoryEntries

                delegate: WallpaperTile {
                    id: tile

                    required property var modelData

                    width: grid.tileWidth

                    thumbnail: WallpaperLibrary.thumbnails[tile.modelData] || ""
                    source: WallpaperLibrary.directory + "/" + tile.modelData
                    poster: root.posterFor(tile.modelData)
                    caption: tile.modelData.split("/").pop()
                    live: tile.modelData.includes("/live/")
                    active: WallpaperLibrary.activePath === tile.modelData

                    playing: inViewport
                    inViewport: {
                        const f = root.flickable;
                        if (!f)
                            return false;
                        const pos = tile.mapToItem(f.contentItem, 0, 0);
                        return pos.y + tile.height > f.contentY && pos.y < f.contentY + f.height;
                    }

                    onClicked: WallpaperLibrary.apply(tile.modelData)
                }
            }
        }
    }
}
