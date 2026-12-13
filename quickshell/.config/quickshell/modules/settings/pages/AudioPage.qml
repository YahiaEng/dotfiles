// modules/settings/pages/AudioPage.qml — page index 3 of the ten-page
// layout (quick-260821-6z1 Task 13, D-01 bundle 4). The real inline
// mixer: composition over the shell's single `AudioBackend` instance,
// threaded through `SettingsState.audioBackend` (Settings.qml relays it
// from shell.qml's own `audioBackendInstance`, the SAME instance the
// audio panel, dashboard and OSD already share — never a second
// instance). `AudioPanel.qml` is not touched at all; its own NavRow here
// still summons it via the existing `sState.panelRequested("audio")`
// relay for the full, unbounded per-app list at a glance.
//
// Device selection passes the real node OBJECT through, never an id: the
// SelectRow model's own `value` field is the node's stable `name`
// (AudioBackend.qml's own always-populated fallback field, not the
// human-readable `deviceLabel()` string), and `onSelected` looks the
// CURRENT node back up by that name before calling
// `setDefaultSink`/`setDefaultSource` — never a cached/stale reference,
// and never the class of id-round-trip bug this repo has already been
// bitten by in a media control (MprisPlayer.uniqueId not round-tripping
// cleanly through a display string).
import QtQuick
import Quickshell.Io
import ".."
import "../common"
import "../../"
import "../../dashboard"

PageBase {
    id: root

    readonly property var audioBackend: root.sState.audioBackend
    property bool deviceProfilesAvailable: false

    Process {
        running: true
        command: ["which", "pavucontrol"]
        onExited: code => root.deviceProfilesAvailable = code === 0
    }
    Process {
        id: deviceProfiles
        environment: AppLaunch.environment
        command: ["pavucontrol"]
    }

    title: "Audio"

    function _findSinkByName(name) {
        if (!root.audioBackend)
            return null;
        var sinks = root.audioBackend.sinks;
        for (var i = 0; i < sinks.length; i++) {
            if (sinks[i].name === name)
                return sinks[i];
        }
        return null;
    }
    function _findSourceByName(name) {
        if (!root.audioBackend)
            return null;
        var sources = root.audioBackend.sources;
        for (var i = 0; i < sources.length; i++) {
            if (sources[i].name === name)
                return sources[i];
        }
        return null;
    }

    AudioControls {
        NavRow {
            visible: root.deviceProfilesAvailable
            label: "PulseAudio Volume Control"
            subtext: "External mixer and level meters"
            helpText: "Opens pavucontrol for level meters and options exposed by the audio server."
            onActivated: deviceProfiles.startDetached()
        }
    }

    SettingsSection {
        title: "Output"
        icon: "volume_up"

        SliderRow {
            label: "Master volume"
            subtext: "Default output device"
            from: 0; to: 1; stepSize: 0.01
            value: root.audioBackend ? root.audioBackend.masterVolume : 0
            enabled: root.audioBackend !== null
            onMoved: (v) => root.audioBackend && root.audioBackend.setMasterVolume(v)
        }
        ToggleRow {
            label: "Mute"
            subtext: "Mute the default output device"
            checked: root.audioBackend ? root.audioBackend.masterMuted : false
            enabled: root.audioBackend !== null
            onToggled: (value) => root.audioBackend && root.audioBackend.setMasterMuted(value)
        }
        SelectRow {
            label: "Output device"
            subtext: "Default audio output"
            model: root.audioBackend ? root.audioBackend.sinks.map(function (n) {
                return { value: n.name, display: root.audioBackend.deviceLabel(n) };
            }) : []
            currentValue: (root.audioBackend && root.audioBackend.defaultSink) ? root.audioBackend.defaultSink.name : ""
            busy: root.audioBackend && root.audioBackend.pendingDevice === "output"
            onSelected: (value) => {
                var node = root._findSinkByName(value);
                if (node && root.audioBackend)
                    root.audioBackend.setDefaultSink(node);
            }
        }
        InfoRow {
            visible: root.audioBackend && root.audioBackend.failedDevice === "output"
            label: "Output device switch failed"
            subtext: "Device switch timed out. Retry or choose another device."
        }
    }

    SettingsSection {
        title: "Input"
        icon: "mic"

        SelectRow {
            label: "Input device"
            subtext: root.audioBackend ? root.audioBackend.streamRouteNote : ""
            model: root.audioBackend ? root.audioBackend.sources.map(function (n) {
                return { value: n.name, display: root.audioBackend.deviceLabel(n) };
            }) : []
            currentValue: (root.audioBackend && root.audioBackend.defaultSource) ? root.audioBackend.defaultSource.name : ""
            busy: root.audioBackend && root.audioBackend.pendingDevice === "input"
            onSelected: (value) => {
                var node = root._findSourceByName(value);
                if (node && root.audioBackend)
                    root.audioBackend.setDefaultSource(node);
            }
        }
        SliderRow {
            label: "Input level"
            subtext: "Default input device"
            from: 0; to: 1; stepSize: 0.01
            value: root.audioBackend ? root.audioBackend.inputVolume : 0
            enabled: root.audioBackend !== null
            onMoved: (v) => root.audioBackend && root.audioBackend.setInputVolume(v)
        }
        ToggleRow {
            label: "Mic mute"
            subtext: "Mute the default input device"
            checked: root.audioBackend ? root.audioBackend.inputMuted : false
            enabled: root.audioBackend !== null
            onToggled: (value) => root.audioBackend && root.audioBackend.setInputMuted(value)
        }
        InfoRow {
            visible: root.audioBackend && root.audioBackend.failedDevice === "input"
            label: "Input device switch failed"
            subtext: "Device switch timed out. Retry or choose another device."
        }
    }

    SettingsSection {
        title: "Per-app mixer"
        icon: "tune"

        // Repeater over the real node objects directly — `modelData` IS
        // the node, never an id looked back up (the exact "pass the
        // object, not an id" idiom this repo's own MediaBackend fix
        // already established for MPRIS players).
        Repeater {
            model: root.audioBackend ? root.audioBackend.streamNodes : []

            // Wrapping Column (quick task 260825-wj2 Task 4) — holds the
            // existing volume slider plus the new mute toggle for the SAME
            // stream. The explicit `width` here is load-bearing: a bare
            // Column derives its width from the MAX of its children, while
            // both row primitives below derive THEIRS from `parent.width` —
            // the exact circular binding `SettingsSection.qml`'s own header
            // already measured at 81px. Binding to the Repeater's own
            // parent (this SettingsSection's content column) breaks the
            // cycle with a real, non-self-referential width, the same fix
            // that file's header describes.
            Column {
                id: streamColumn
                required property var modelData
                width: parent ? parent.width : 0

                SliderRow {
                    id: streamRow

                    // Static label (RowIndex's jump-key match is by exact
                    // label, and a per-stream dynamic label would collide
                    // with itself across Repeater instances — the same
                    // reasoning InputPage.qml's per-device rows already
                    // apply); the real per-app name rides as subtext.
                    label: "Per-app volume"
                    subtext: root.audioBackend ? root.audioBackend.streamLabel(streamColumn.modelData) : ""
                    from: 0; to: 1; stepSize: 0.01
                    value: (streamColumn.modelData && streamColumn.modelData.audio) ? streamColumn.modelData.audio.volume : 0
                    onMoved: (v) => root.audioBackend && root.audioBackend.setStreamVolume(streamColumn.modelData, v)
                }
                ToggleRow {
                    // STATIC label, same reasoning as the slider above.
                    label: "Per-app mute"
                    subtext: root.audioBackend ? root.audioBackend.streamLabel(streamColumn.modelData) : ""
                    checked: (streamColumn.modelData && streamColumn.modelData.audio) ? streamColumn.modelData.audio.muted : false
                    // The node OBJECT, never an id (this repo's standing
                    // MPRIS lesson) — `setStreamMuted` reads it directly.
                    onToggled: (v) => root.audioBackend && root.audioBackend.setStreamMuted(streamColumn.modelData, v)
                }
            }
        }
        InfoRow {
            visible: !root.audioBackend || root.audioBackend.streamNodes.length === 0
            label: "Nothing playing"
            subtext: "Play audio in an app to see its volume."
        }

        NavRow {
            label: "Full mixer"
            subtext: "Open all app volume controls"
            onActivated: root.sState.panelRequested("audio")
        }
    }

    SettingsSection {
        title: "Interface sounds"
        icon: "graphic_eq"
        SelectRow {
            label: "Sound profile"
            model: InterfaceSounds.profiles
            currentValue: AppearanceStyle.sound
            enabled: !AppearanceStyle.busy
            onSelected: value => AppearanceStyle.apply("--sound", value)
        }
        ToggleRow {
            label: "Control sounds"
            subtext: "Sounds for buttons and switches"
            checked: Prefs.getValue("sound.controls")
            onToggled: value => Prefs.setValue("sound.controls", value)
        }
        ToggleRow {
            label: "Notification sounds"
            subtext: "Chime for notification popups"
            checked: Prefs.getValue("sound.notifications")
            onToggled: value => Prefs.setValue("sound.notifications", value)
        }
        SliderRow {
            label: "Interface volume"
            from: 0; to: 1; stepSize: 0.05
            value: Prefs.getValue("sound.volume")
            onMoved: value => Prefs.setValue("sound.volume", value)
        }
        SelectRow {
            activationSound: ""
            id: audition
            label: "Preview action"
            property string cue: "confirm"
            model: InterfaceSounds.cues.map(c => ({value: c, display: c[0].toUpperCase() + c.slice(1)}))
            currentValue: cue
            onSelected: value => { cue = value; InterfaceSounds.play(cue, true); }
        }
        NavRow {
            activationSound: ""
            label: "Preview sound"
            icon: "play_arrow"
            onActivated: InterfaceSounds.play(audition.cue, true)
        }
    }}
