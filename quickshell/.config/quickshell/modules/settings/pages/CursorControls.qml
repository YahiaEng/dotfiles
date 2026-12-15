import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../common"
import "../../"
import "../../dashboard"

SettingsSection {
    id: cursorSection
    title: "Cursor"
    icon: "arrow_selector_tool"
    readonly property var selection: ThemeSnapshot.data.cursor ?? saved.legacy
    property string shape: "default"
    property int frame: 0
    property string error: ""
    readonly property var artwork: selection.shapes?.[shape] ?? ({hot: [4, 3], frames: 1, loop: false})
    readonly property bool looped: artwork.loop
    readonly property bool transition: !looped && artwork.frames > 1
    readonly property var states: [
        ["default", "Arrow"], ["pointer", "Link"], ["wait", "Busy"], ["progress", "Working"],
        ["grab", "Grab"], ["grabbing", "Grabbing"], ["copy", "Copy"], ["move", "Move"],
        ["not-allowed", "Forbidden"], ["text", "Text"], ["crosshair", "Crosshair"], ["ew-resize", "Resize"]
    ]
    readonly property var hot: artwork.hot
    readonly property string dataDir: Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"

    function play() {
        frames.stop()
        frame = transition && !selection.animate ? artwork.frames - 1 : 0
        if (visible && selection.animate && (transition || looped))
            frames.start()
    }
    onShapeChanged: Qt.callLater(play)
    onSelectionChanged: Qt.callLater(play)
    onVisibleChanged: Qt.callLater(play)
    Timer {
        id: frames
        interval: cursorSection.looped ? 300 : 30
        repeat: true
        onTriggered: {
            cursorSection.frame = cursorSection.looped ? (cursorSection.frame + 1) % cursorSection.artwork.frames : cursorSection.frame + 1
            if (!cursorSection.looped && cursorSection.frame >= cursorSection.artwork.frames - 1) stop()
        }
    }

    FileView {
        id: saved
        property var legacy: ({size: 32, tilt: true, animate: true, theme: ""})
        path: ThemeSnapshot.data.cursor === undefined ? ThemeSnapshot.directory + "/cursor.json" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { legacy = JSON.parse(text()); }
            catch (error) { console.warn("Could not read cursor settings:", error); }
        }
    }
    Process {
        id: apply
        onExited: (code) => {
            cursorSection.error = code === 0 ? "" : "Could not apply cursor settings."
            ThemeSnapshot.refresh()
        }
    }
    function change(key, value) {
        apply.command = [Quickshell.env("HOME") + "/.config/theme-engine/atlas-cursor", "set", key, JSON.stringify(value)]
        apply.running = true
    }
    SelectRow {
        label: "Cursor style"
        enabled: !apply.running
        busy: apply.running && apply.command[2] === "style"
        model: (AppearanceStyle.manifest.cursors ?? ["facet", "comet"]).map(name => ({
            value: name,
            display: ({ "home-computer": "Home Computer", macos: "macOS" })[name] ?? name.charAt(0).toUpperCase() + name.slice(1)
        }))
        currentValue: cursorSection.selection.style ?? "facet"
        onSelected: value => cursorSection.change("style", value)
    }
    SelectRow {
        label: "Cursor size"
        enabled: !apply.running
        model: [24, 28, 32, 40, 48, 64].map(n => ({value: String(n), display: n + " px"}))
        currentValue: String(cursorSection.selection.size)
        onSelected: value => cursorSection.change("size", Number(value))
    }
    ToggleRow {
        label: "Directional tilt"
        enabled: !apply.running
        checked: cursorSection.selection.tilt
        onToggled: value => cursorSection.change("tilt", value)
    }
    ToggleRow {
        label: "Animate cursor states"
        enabled: !apply.running
        checked: cursorSection.selection.animate
        onToggled: value => cursorSection.change("animate", value)
    }
    SelectRow {
        label: "Preview state"
        model: cursorSection.states.map(s => ({value: s[0], display: s[1]}))
        currentValue: cursorSection.shape
        onSelected: value => cursorSection.shape = value
    }
    Item {
        id: sample
        width: parent.width
        height: 100
        clip: true
        Rectangle { width: parent.width / 2; height: parent.height; color: Colours.cursorSampleLight }
        Rectangle { x: parent.width / 2; width: parent.width / 2; height: parent.height; color: Colours.cursorSampleDark }
        Repeater {
            model: area.containsMouse ? 1 : 2
            Image {
                required property int index
                width: cursorSection.selection.size
                height: width
                sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                readonly property real hx: width * cursorSection.hot[0] / 32
                readonly property real hy: height * cursorSection.hot[1] / 32
                x: area.containsMouse ? area.mouseX - hx : sample.width * (index + .5) / 2 - width / 2
                y: area.containsMouse ? area.mouseY - hy : (sample.height - height) / 2
                readonly property int imageFrame: Math.min(cursorSection.frame, (cursorSection.selection.shapes?.[cursorSection.shape]?.frames ?? 1) - 1)
                source: cursorSection.selection.theme ? "file://" + cursorSection.dataDir + "/icons/" + cursorSection.selection.theme + "/preview/" + cursorSection.shape + "-" + imageFrame + ".svg" : ""
                id: glyph
                transform: Rotation { origin.x: glyph.hx; origin.y: glyph.hy; angle: area.angle }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            cursorShape: Qt.BlankCursor
            property real angle: 0
            property real lastX: 0
            property double lastTime: 0
            onEntered: { lastTime = Date.now(); lastX = mouseX }
            onPositionChanged: {
                const now = Date.now()
                const dx = mouseX - lastX
                if (cursorSection.selection.tilt && ["default", "pointer"].includes(cursorSection.shape)) {
                    const fraction = Math.min(1, Math.abs(dx) / Math.max(1, now - lastTime) / 5)
                    angle = Math.sign(dx) * 60 * fraction * (2 - fraction)
                    settle.restart()
                } else angle = 0
                lastTime = now
                lastX = mouseX
            }
            onExited: angle = 0
            Behavior on angle { NumberAnimation { duration: Motion.staggerOffsetDuration } }
            Timer { id: settle; interval: 50; onTriggered: area.angle = 0 }
        }
    }
    ShellText { visible: cursorSection.error.length > 0; text: cursorSection.error; color: Colours.error }
}
