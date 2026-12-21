// modules/filepicker/FilePicker.qml — an in-shell "Open File…" window.
//
// Ported from caelestia-dots/shell @ 1d0e5a5 (components/filedialog/),
// vendored with provenance at .planning/notes/caelestia-filepicker/.
//
// In-shell fallback for Settings when the FileChooser portal is unavailable.
//
// Usage — declare one inline and `open()` it; `accepted(path)` fires with
// an absolute path, `rejected()` on cancel or window close:
//
//     FilePicker {
//         id: browse
//         title: "Select an image"
//         filterLabel: "Image files"
//         nameFilters: ["*.png", "*.jpg"]
//         onAccepted: path => { ... }
//     }
//
// LazyLoader, not a bare FloatingWindow: the window is only constructed on
// first open, so a page that merely declares a picker costs nothing until
// the button is pressed.
import QtQuick
import Quickshell
import ".."
import "../dashboard"

LazyLoader {
    id: loader

    property string title: "Select a file"
    property string filterLabel: "All files"
    // Glob patterns, FolderListModel's own `nameFilters` vocabulary.
    property var nameFilters: ["*"]
    // Where the picker opens. Empty means $HOME.
    property string startPath: ""

    // ── Directory mode (quick task 260827-np1, operator round 6) ──────
    // The picker was file-only: `selectionValid` below rejects anything
    // with `isDir`, so a caller that needs a FOLDER had no way to ask.
    // Added generically rather than special-cased for one call site —
    // "pick a directory" is an ordinary thing for a file picker to do.
    //
    // In this mode Select resolves to the highlighted folder when one is
    // highlighted, and otherwise to the folder you are CURRENTLY IN,
    // which is how every desktop folder chooser behaves: you navigate
    // into the thing you want and press Select.
    property bool selectDirectories: false

    signal accepted(string path)
    signal rejected

    function open(): void {
        if (loader.item) MacWindows.restore(loader.item);
        loader.activeAsync = true;
    }

    function close(): void {
        loader.rejected();
    }

    onAccepted: loader.activeAsync = false
    onRejected: loader.activeAsync = false

    FloatingWindow {
        id: win
        visible: !macHeader.minimized

        // The picker's own navigation state and the API the three child
        // components read. Declared before any construction-time use.
        property string currentPath: loader.startPath.length > 0 ? loader.startPath : (Quickshell.env("HOME") || "/")

        readonly property url folderUrl: "file://" + win.currentPath
        readonly property var nameFilters: loader.nameFilters
        readonly property string filterLabel: loader.filterLabel
        // Mirrored onto `win` because the sub-components are handed
        // `picker: win`, not the loader — an unmirrored property reads
        // `undefined` in FpFooter with no error at all.
        readonly property bool selectDirectories: loader.selectDirectories

        readonly property var currentEntry: body.currentEntry
        readonly property bool selectionValid: {
            const e = win.currentEntry;
            if (loader.selectDirectories) {
                // Always confirmable: with no highlight the current
                // folder is the answer, so there is no dead-button state
                // to explain.
                return !e || e.isDir;
            }
            if (!e || e.isDir)
                return false;
            if (win.nameFilters.indexOf("*") !== -1)
                return true;
            for (let i = 0; i < win.nameFilters.length; i++) {
                const pat = String(win.nameFilters[i]).toLowerCase();
                if (pat.indexOf("*.") === 0 && pat.slice(2) === e.suffix)
                    return true;
            }
            return false;
        }

        function navigateTo(path: string): void {
            if (!path || path.length === 0)
                return;
            win.currentPath = path;
            body.clearSelection();
        }

        function navigateUp(): void {
            const p = win.currentPath;
            if (p === "/")
                return;
            const cut = p.lastIndexOf("/");
            win.navigateTo(cut <= 0 ? "/" : p.slice(0, cut));
        }

        function isImageSuffix(suffix: string): bool {
            // Caelestia's Images.validImageExtensions, plus the animated and
            // raw-ish formats a wallpaper directory on this host actually
            // holds (measured: jpg/png/webp/gif present under
            // ~/Pictures/Wallpapers).
            return ["jpg", "jpeg", "png", "webp", "tif", "tiff", "svg", "gif", "bmp", "avif"].indexOf(String(suffix).toLowerCase()) !== -1;
        }

        function glyphForSuffix(suffix: string): string {
            const s = String(suffix).toLowerCase();
            if (["mp4", "mkv", "webm", "mov", "avi", "m4v"].indexOf(s) !== -1)
                return "movie";
            if (["mp3", "flac", "ogg", "wav", "m4a", "opus"].indexOf(s) !== -1)
                return "music_note";
            if (["pdf"].indexOf(s) !== -1)
                return "picture_as_pdf";
            if (["zip", "tar", "gz", "xz", "zst", "7z", "rar"].indexOf(s) !== -1)
                return "folder_zip";
            if (["txt", "md", "conf", "toml", "json", "yaml", "yml", "ini", "log"].indexOf(s) !== -1)
                return "description";
            if (["sh", "bash", "fish", "zsh", "py", "js", "qml", "lua", "c", "cpp", "rs", "go"].indexOf(s) !== -1)
                return "code";
            return "draft";
        }

        title: loader.title
        color: Colours.surface
        implicitWidth: Math.min(1000, (screen?.width || 1280) - 24)
        implicitHeight: Math.min(600, Math.round((screen?.height || 800) * 0.78))
        minimumSize.width: 480
        minimumSize.height: Math.min(340, implicitHeight)

        // A window dismissed by its own titlebar must resolve the promise
        // too, or a caller awaiting `accepted`/`rejected` hangs forever.
        onVisibleChanged: {
            if (!visible && !macHeader.minimized)
                loader.rejected();
        }

        PixelFrame { anchors.fill: parent; visible: AppearanceStyle.pixel; surface: "transparent"; z: 2 }
        MacTitleBar {
            id: macHeader
            artwork: "files"
            targetWindow: win
            onCloseRequested: loader.close()
        }
        Row {
            focus: true
            Keys.onEscapePressed: loader.close()
            anchors.fill: parent
            anchors.topMargin: macHeader.height
            spacing: 0

            FpSidebar {
                id: side

                height: parent.height
                picker: win
            }

            Column {
                width: parent.width - side.width
                height: parent.height
                spacing: 0

                FpHeaderBar {
                    id: head

                    width: parent.width
                    picker: win
                }

                FpFolderContents {
                    id: body

                    width: parent.width
                    height: parent.height - head.height - foot.height
                    picker: win

                    onEntered: path => win.navigateTo(path)
                    onChosen: path => loader.accepted(path)
                }

                FpFooter {
                    id: foot

                    width: parent.width
                    picker: win

                    onCancelled: loader.rejected()
                    onConfirmed: {
                        if (!win.selectionValid)
                            return;
                        if (loader.selectDirectories) {
                            // Highlighted folder if there is one, else the
                            // folder we are standing in.
                            const e = win.currentEntry;
                            loader.accepted(e && e.isDir ? e.path : win.currentPath);
                            return;
                        }
                        loader.accepted(win.currentEntry.path);
                    }
                }
            }
        }
    }
}
