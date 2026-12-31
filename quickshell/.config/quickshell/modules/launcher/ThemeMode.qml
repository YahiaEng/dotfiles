import QtQuick
import QtQuick.Controls.Basic as Basic
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

FocusScope {
    id: root
    required property bool dismissing
    signal dismissRequested()

    // Keep distinct selections while moving between Themes and Colors.
    readonly property bool colors: LauncherState.mode === "palette"
    property string themeId: AppearanceStyle.desktop
    property string colorId: AppearanceStyle.paletteName
    // Only animate deliberate card movements. The layer can open with a zero size.
    property bool movingCards: false
    onWidthChanged: movingCards = false
    onHeightChanged: movingCards = false
    property bool enteredFromThemes: false
    property bool searching: false
    property bool inspecting: false
    property bool comparing: false
    property int scene: 2
    readonly property bool narrow: width < 650
    readonly property bool shortView: height < 650
    readonly property real gap: Math.max(6, Math.min(16, height * 0.018))
    readonly property var themes: AppearanceStyle.catalog.map(item => {
        const name = AppearanceStyle.selection.desktops?.[item.id]?.palette || item.palette;
        return {id: item.id, label: item.name, paletteLabel: pretty(name)};
    })
    property var palettes: []
    readonly property var entries: colors ? palettes : themes
    readonly property string activeId: colors ? AppearanceStyle.paletteName : AppearanceStyle.desktop
    readonly property var activeEntry: entries.find(item => item.id === activeId)
    readonly property int index: Math.max(0, entries.findIndex(item => item.id === (colors ? colorId : themeId)))
    readonly property var selected: entries[index]
    readonly property bool isActive: selected?.id === activeId
    readonly property var swatches: colors ? selected?.swatches ?? [] :
        palettes.find(item => item.label === selected?.paletteLabel)?.swatches ?? []
    readonly property var matches: searching ? entries.filter(item =>
        item.label.toLowerCase().includes(search.text.trim().toLowerCase())
        || item.id.includes(search.text.trim().toLowerCase())) : []

    function pretty(name) {
        const names = { materialyou: "Material You", rosepine: "Rosé Pine", tokyonight: "Tokyo Night" };
        return name.split("-").map(word => names[word] || word.charAt(0).toUpperCase() + word.slice(1)).join(" ");
    }

    // Sort paint chips around the hue wheel. Equal accents stay together.
    function chip(item) {
        const p = item.palette;
        const tint = Qt.color(p.primary);
        return {
            id: item.name, label: pretty(item.name), palette: p,
            hue: tint.hsvHue < 0 ? 1 : tint.hsvHue,
            tone: Qt.color(p.surface).hslLightness > 0.5 ? "Light" : "Dark",
            swatches: [p.primary, p.secondary, p.tertiary, p.error]
        };
    }

    Process {
        id: catalog
        running: true
        command: [Quickshell.env("HOME") + "/.config/theme-engine/theme-preview"]
        stdout: StdioCollector { id: output }
        onExited: code => {
            if (code !== 0) return;
            try {
                root.palettes = JSON.parse(output.text).filter(item => item.palette)
                    .map(item => root.chip(item)).sort((a, b) => a.hue - b.hue);
            } catch (error) {
                console.warn("Could not read the theme preview catalog", error);
            }
        }
    }

    function choose(i) {
        if (!entries.length) return;
        const id = entries[(i + entries.length) % entries.length].id;
        movingCards = true;
        if (colors) colorId = id;
        else themeId = id;
    }

    function switchMode(toColors) {
        if (colors === toColors) return;
        if (toColors) enteredFromThemes = true;
        LauncherState.mode = toColors ? "palette" : "theme";
    }

    function find(initial) {
        searching = true;
        search.text = initial;
        search.cursorPosition = initial.length;
        search.forceActiveFocus();
    }

    function closeSearch() {
        searching = false;
        search.text = "";
        keys.forceActiveFocus();
    }

    function jump(item) {
        if (!item) return;
        choose(entries.findIndex(entry => entry.id === item.id));
        closeSearch();
    }

    function inspect() {
        comparing = false;
        inspecting = !inspecting && !!selected;
    }

    function back() {
        if (searching) closeSearch();
        else if (inspecting) inspect();
        else if (colors && enteredFromThemes) switchMode(false);
        else if (LauncherState.navStack.length) LauncherState.mode = LauncherState.modeMenu;
        else dismissRequested();
    }

    function applySelection() {
        if (!selected || isActive || comparing || dismissing || AppearanceStyle.busy) return;
        AppearanceStyle.apply(colors ? "--palette" : "--desktop", selected.id);
        dismissRequested();
    }

    Component.onCompleted: enteredFromThemes = !colors
    onColorsChanged: {
        movingCards = false;
        comparing = false;
        inspecting = false;
        if (searching) closeSearch();
    }
    onActiveFocusChanged: if (!activeFocus) comparing = false

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (root.dismissing || event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) return;
            switch (event.key) {
            case Qt.Key_Escape:
            case Qt.Key_Backspace: root.back(); break;
            case Qt.Key_Tab:
            case Qt.Key_Backtab:
                if (!root.inspecting) root.switchMode(!root.colors);
                break;
            case Qt.Key_Left:
            case Qt.Key_Up: root.choose(root.index - 1); break;
            case Qt.Key_Right:
            case Qt.Key_Down: root.choose(root.index + 1); break;
            case Qt.Key_Space: if (!event.isAutoRepeat) root.inspect(); break;
            case Qt.Key_Return:
            case Qt.Key_Enter: if (!event.isAutoRepeat) root.applySelection(); break;
            default:
                if (root.inspecting) {
                    if (event.key === Qt.Key_B) root.comparing = true;
                    else if (!root.colors && event.key >= Qt.Key_1 && event.key <= Qt.Key_3)
                        root.scene = event.key - Qt.Key_1;
                    else return;
                } else if (event.key === Qt.Key_Slash) root.find("");
                else if (event.text && event.text >= " ") root.find(event.text);
                else return;
            }
            event.accepted = true;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_B && !event.isAutoRepeat) root.comparing = false;
        }
    }

    // Keep the desktop visible between the cards and the floating controls.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.dismissRequested()
        onWheel: event => {
            if (event.angleDelta.y) root.choose(root.index + (event.angleDelta.y < 0 ? 1 : -1));
        }
    }

    Column {
        id: browser
        anchors.centerIn: parent
        visible: !root.inspecting && !root.searching
        spacing: root.gap

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Colours.surfaceContainer
            radius: AppearanceStyle.controlRadius(14)
            border.color: Colours.outlineVariant
            MouseArea { anchors.fill: parent }
            width: tabs.width + 8
            height: tabs.height + 8
            Row {
                id: tabs
                anchors.centerIn: parent
                spacing: 3
                Repeater {
                    model: ["Themes", "Colors"]
                    PressButton {
                        required property int index
                        required property string modelData
                        width: root.narrow ? 98 : 116
                        compact: root.shortView
                        text: modelData
                        prominent: root.colors === (index === 1)
                        onClicked: root.switchMode(index === 1)
                    }
                }
            }
        }

        Item {
            id: deck
            readonly property real unit: Math.max(1, Math.min(root.width * (root.narrow ? 0.013 : 0.0077),
                (root.height - tabs.height - footer.height - 8 - root.gap * 4 - 40) / 44, 9.6))
            width: root.width
            height: 43 * unit
            Repeater {
                model: root.entries
                PressCard {
                    required property int index
                    required property var modelData
                    position: index
                    total: root.entries.length
                    selection: root.index
                    colors: !!modelData.palette
                    current: modelData.id === root.activeId
                    entry: modelData
                    compact: root.narrow
                    unit: deck.unit
                    moving: root.movingCards
                    onPicked: selected ? root.inspect() : root.choose(index)
                }
            }
            Text {
                anchors.centerIn: parent
                style: Text.Outline
                styleColor: Colours.surface
                visible: !root.selected
                text: root.colors && !catalog.running ? "Colors unavailable" : "Loading…"
                color: Colours.onSurface
                font.pixelSize: 18
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Colours.surfaceContainer
            radius: AppearanceStyle.controlRadius(14)
            border.color: Colours.outlineVariant
            MouseArea { anchors.fill: parent }
            id: footer
            width: Math.max(description.width, controls.width) + 22
            height: description.height + controls.height + 24
            Column {
                anchors.centerIn: parent
                spacing: 6
                Row {
                    id: description
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.narrow ? 6 : 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.selected?.label ?? ""
                        color: Colours.onSurface
                        font.family: "Inter"
                        font.weight: Font.Bold
                        font.pixelSize: root.narrow ? 18 : 24
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, root.width * 0.48)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.isActive
                        text: "✓ Active"
                        color: Colours.onSurface
                        font.pixelSize: 14
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root.narrow && text.length > 0
                        text: root.colors ? (AppearanceStyle.manifest.name ?? "") + " · " + (root.selected?.tone ?? "")
                            : root.selected?.label !== root.selected?.paletteLabel ? root.selected?.paletteLabel ?? "" : ""
                        color: Qt.alpha(Colours.onSurface, 0.85)
                        font.pixelSize: 15
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.width > 540
                        spacing: 4
                        Repeater {
                            model: root.swatches
                            Rectangle {
                                required property string modelData
                                height: 15
                                width: 15
                                radius: 8
                                color: modelData
                                border.color: Qt.alpha(Colours.highlightWhite, 0.3)
                            }
                        }
                    }
                    PressButton {
                        text: "Find"
                        symbol: "search"
                        compact: true
                        onClicked: root.find("")
                    }
                }

                Row {
                    id: controls
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.narrow ? 6 : 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.width >= 820
                        text: "← →  Select     Tab  Switch     /  Find"
                        font.family: "IBM Plex Mono"
                        color: Qt.alpha(Colours.onSurface, 0.85)
                        font.pixelSize: 13
                    }
                    PressButton { text: "Previous"; symbol: "arrow_back"; onClicked: root.choose(root.index - 1) }
                    PressButton {
                        text: root.narrow ? "Preview" : "Preview   Space"
                        enabled: !!root.selected
                        prominent: true
                        onClicked: root.inspect()
                    }
                    PressButton { text: "Next"; symbol: "arrow_forward"; onClicked: root.choose(root.index + 1) }
                    PressButton {
                        text: root.narrow ? "Apply" : "Apply   Enter"
                        enabled: !!root.selected && !root.isActive && !AppearanceStyle.busy
                        onClicked: root.applySelection()
                    }
                }
            }
        }
    }

    Loader {
        anchors.centerIn: parent
        // Preserve the 16:10 sample inside a floating frame on portrait outputs.
        readonly property real availableHeight: Math.min(930, root.height * 0.84)
        width: Math.max(1, Math.min(1350, root.width * (root.narrow ? 0.94 : 0.82), (availableHeight - 90) * 1.6 + 20))
        height: Math.min(availableHeight, (width - 20) / 1.6 + (width < 620 && !root.colors ? 130 : 90))
        active: root.inspecting
        sourceComponent: PressPreview { picker: root }
    }

    Item {
        anchors.fill: parent
        visible: root.searching
        MouseArea { anchors.fill: parent; onClicked: root.closeSearch() }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(440, root.width - 24)
            height: search.height + list.height + 38
            radius: 14
            color: Colours.surfaceContainer
            border.color: Qt.alpha(Colours.onSurface, 0.4)
            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                Basic.TextField {
                    id: search
                    width: parent.width
                    height: 42
                    leftPadding: 12
                    font.pixelSize: 16
                    color: Colours.onSurface
                    placeholderTextColor: Qt.alpha(color, 0.7)
                    placeholderText: root.colors ? "Find colors" : "Find a theme"
                    background: Rectangle { radius: 6; color: Colours.surfaceContainerHighest }
                    onTextChanged: list.currentIndex = 0
                    Keys.onEscapePressed: root.closeSearch()
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    onAccepted: root.jump(root.matches[list.currentIndex])
                }
                ListView {
                    id: list
                    width: parent.width
                    height: Math.min(root.height * 0.48, Math.max(1, count) * 40)
                    model: root.matches
                    clip: true
                    keyNavigationWraps: true
                    delegate: PressButton {
                        required property var modelData
                        width: list.width
                        height: 40
                        text: modelData.label
                        prominent: ListView.isCurrentItem
                        onClicked: root.jump(modelData)
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !list.count
                        text: "No matches"
                        color: Colours.onSurface
                    }
                }
            }
        }
    }
}
