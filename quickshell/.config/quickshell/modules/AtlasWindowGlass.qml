import QtQuick
import Qt.labs.folderlistmodel
import Quickshell

// The translucent window fill below this item also covers missing wallpaper.
Item {
    id: root
    readonly property bool active: visible && Prefs.getValue("appearance.windowMaterial") === "liquid-glass"

    PixelFrame { anchors.fill: parent; visible: AppearanceStyle.pixel; surface: Colours.surface; z: 2 }
    GlassRim {
        anchors.fill: parent
        visible: root.active
        cornerRadius: 16
        z: 1
    }
    Loader {
        anchors.fill: parent
        active: root.active && !Compositor.nativeWindowLens
        sourceComponent: Item {
            id: glass

            readonly property url themeFolder: "file://" + Quickshell.env("HOME").split("/").map(encodeURIComponent).join("/") + "/.local/state/theme"

            // The picker atomically replaces current.jpg, including for video posters.
            // Watch the directory so changing the target of that symlink is visible.
            FolderListModel {
                id: files
                folder: glass.themeFolder
                nameFilters: ["current.jpg"]
                showDirs: false
                onStatusChanged: if (status === FolderListModel.Ready) glass.refresh()
                onDataChanged: glass.refresh()
                onRowsInserted: glass.refresh()
                onRowsRemoved: glass.refresh()
            }

            function refresh() {
                Qt.callLater(loadWallpaper);
            }

            function loadWallpaper() {
                photo.source = "";
                if (files.count > 0)
                    photo.source = files.get(0, "fileUrl");
            }

            // Bound the backing luminance using both text roles. This only changes on palette edits.
            readonly property color mainInk: Colours.onSurface
            readonly property color secondaryInk: Colours.onSurfaceVariant
            readonly property color surface: Colours.surface

            function luminance(color) {
                function linear(v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
                return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
            }

            readonly property real faintInk: Math.min(luminance(mainInk), luminance(secondaryInk))
            readonly property real brightInk: Math.max(luminance(mainInk), luminance(secondaryInk))
            readonly property bool darkBacking: luminance(surface) < (faintInk + brightInk) / 2

            Image {
                id: photo
                visible: false
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(960, 960)
            }

            ShaderEffect {
                anchors.fill: parent
                visible: photo.status === Image.Ready
                property var wallpaper: photo
                property vector2d panelSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                readonly property real aspectRatio: (width / Math.max(1, height)) * (photo.implicitHeight / Math.max(1, photo.implicitWidth))
                property vector2d cropScale: Qt.vector2d(Math.min(1, aspectRatio), Math.min(1, 1 / Math.max(0.001, aspectRatio)))
                property color tint: glass.surface
                property vector2d lumaRange: glass.darkBacking
                    ? Qt.vector2d(0, Math.max(0, (glass.faintInk + 0.05) / 4.6 - 0.05))
                    : Qt.vector2d(Math.min(1, (glass.brightInk + 0.05) * 4.6 - 0.05), 1)
                opacity: 0.82
                fragmentShader: Qt.resolvedUrl("shaders/window-glass.frag.qsb")
            }
        }
    }
}
