import QtQuick
import Quickshell
import ".."
import "../dashboard"

Item {
    id: root

    property string query: ""
    property var dismissCallback: null
    property bool previewEnabled: true
    property bool returnToDesktopThemes: false

    required property var entries
    required property bool loading
    property bool ready: false
    property bool filtering: false
    property var results: []
    property bool submitted: false
    readonly property string appliedTheme: AppearanceStyle.paletteName
    readonly property var selected: results[view.currentIndex]
    readonly property int count: results.length
    readonly property int columns: Math.max(1, count)
    property alias currentIndex: view.currentIndex

    implicitHeight: view.height + controls.implicitHeight + Design.spacingXs

    function filter(preferred) {
        filtering = true;
        const search = query.trim().toLowerCase();
        results = entries.filter(entry => entry.label.toLowerCase().includes(search)
            || entry.name.includes(search));
        const index = results.findIndex(entry => entry.name === preferred);
        const appliedIndex = results.findIndex(entry => entry.name === appliedTheme);
        const target = Math.max(0, index >= 0 ? index : appliedIndex);
        view.currentIndex = target;
        if (results.length) view.positionViewAtIndex(target, PathView.Center);
        filtering = false;
        updatePreview();
    }

    function activate() {
        const entry = selected;
        if (!previewEnabled || !entry || submitted)
            return;

        submitted = true;
        if (entry.name !== appliedTheme)
            AppLaunch.execDetached([Quickshell.env("HOME") + "/.config/theme-engine/theme-apply", entry.name]);
        if (dismissCallback)
            dismissCallback();
    }

    function updatePreview() {
        // Setting the model can temporarily select the first row. Avoid
        // recoloring the entire shell until the saved selection is restored.
        if (filtering) return;
        const entry = selected;
        Colours.previewPalette = previewEnabled && entry && entry.name !== appliedTheme ? entry.palette : null;
    }

    function refreshResults() { filter(selected?.name ?? appliedTheme); }
    Component.onCompleted: {
        ready = true;
        refreshResults();
    }
    onEntriesChanged: if (ready) refreshResults()
    onQueryChanged: if (ready) refreshResults()
    onSelectedChanged: updatePreview()
    onAppliedThemeChanged: updatePreview()
    onPreviewEnabledChanged: updatePreview()
    Component.onDestruction: Colours.previewPalette = null

    PickerCarousel {
        id: view
        model: root.results
        highlightMoveDuration: root.filtering || !Motion.motionEnabled ? 0 : Motion.leafShort2Duration

        WheelHandler {
            orientation: Qt.Vertical
            onWheel: event => {
                if (root.count > 1 && event.angleDelta.y !== 0)
                    view.currentIndex = (view.currentIndex + (event.angleDelta.y < 0 ? 1 : -1) + root.count) % root.count;
            }
        }

        delegate: Item {
            id: tile

            required property var modelData
            required property int index
            readonly property bool current: PathView.isCurrentItem
            readonly property bool onCarousel: PathView.onPath
            readonly property var palette: modelData.palette ?? Colours

            width: view.itemWidth
            height: view.height
            z: PathView.itemZ ?? 0
            scale: current ? 1 : (onCarousel ? 0.8 : 0)
            visible: onCarousel

            Behavior on scale {
                enabled: !root.filtering && Motion.motionEnabled
                NumberAnimation {
                    duration: Motion.standardDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.standardEasing
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: Design.spacingXs

                Rectangle {
                    id: card
                    width: view.cardWidth
                    height: view.cardHeight
                    radius: 16
                    color: tile.palette.surface
                    border.width: tile.current ? 2 : 1
                    border.color: tile.current ? tile.palette.primary : tile.palette.outline

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Design.spacingSm
                        radius: 8
                        color: tile.palette.surfaceVariant

                        ShellText {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -parent.height * 0.13
                            text: "Aa"
                            color: tile.palette.onSurfaceVariant
                            font.pixelSize: Math.max(16, Math.round(parent.height * 0.42))
                            font.weight: Font.DemiBold
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round(parent.height * 0.13)
                            spacing: Design.spacingXs

                            Repeater {
                                model: [tile.palette.primary, tile.palette.secondary, tile.palette.tertiary, tile.palette.error]
                                Rectangle {
                                    required property color modelData
                                    width: Math.round(card.width * 0.125)
                                    height: Math.max(4, Math.round(card.height * 0.12))
                                    radius: height / 2
                                    color: modelData
                                }
                            }
                        }
                    }
                }

                ShellText {
                    width: view.cardWidth
                    text: tile.modelData.label
                    color: tile.current ? Colours.onSurface : Colours.onSurfaceVariant
                    font.pixelSize: Design.settingsFontSub
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: tile.onCarousel
                onClicked: {
                    if (tile.current)
                        root.activate();
                    else
                        view.currentIndex = tile.index;
                }
            }
        }
    }

    ShellText {
        anchors.centerIn: view
        visible: root.count === 0
        text: root.loading ? "Loading palettes…" : root.entries.length === 0
            ? "Couldn’t load palettes" : "No matching palettes"
        color: Colours.onSurfaceVariant
        font.pixelSize: Design.settingsFontRow
    }

    ShellText {
        id: controls
        readonly property string escapeHint: root.returnToDesktopThemes ? "Esc Back"
            : root.selected?.name === root.appliedTheme ? "Esc Close" : "Esc Cancel"
        anchors.top: view.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.count > 0
        text: (root.selected?.name === root.appliedTheme ? "Current palette  ·  ← → Preview"
            : root.selected?.palette ? "← → Preview  ·  Enter Apply" : "Preview unavailable  ·  Enter Apply")
            + "  ·  " + escapeHint
        color: Colours.onSurfaceVariant
        font.pixelSize: Design.settingsFontSub
    }
}
