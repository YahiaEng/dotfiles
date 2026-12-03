pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: sounds
    readonly property var profiles: [
        {value: "atlas", display: "KDE Ocean"},
        {value: "felt", display: "Kenney · Tactile"},
        {value: "oxygen", display: "KDE Oxygen"},
        {value: "yaru", display: "Ubuntu Yaru"},
        {value: "prism", display: "Kenney · Glass"}
    ]
    readonly property var samples: ({
        oxygen: {
            click: "oxygen/window-pin.ogg",
            tick: "oxygen/window-move-start.ogg",
            on: "oxygen/power-plug.ogg",
            off: "oxygen/power-unplug.ogg",
            launch: "oxygen/window-unshaded.ogg",
            place: "oxygen/window-move-end.ogg",
            resize: "oxygen/window-maximized.ogg",
            confirm: "oxygen/completion-success.ogg",
            dismiss: "oxygen/window-close.ogg",
            notification: "oxygen/message-new-instant.ogg",
            undo: "oxygen/window-unpin.ogg"
        },
        yaru: {
            click: "yaru/audio-volume-change.oga",
            tick: "kenney/scroll_001.ogg",
            on: "yaru/power-plug.oga",
            off: "yaru/power-unplug.oga",
            launch: "kenney/open_002.ogg",
            place: "kenney/drop_002.ogg",
            resize: "kenney/maximize_001.ogg",
            confirm: "yaru/complete.oga",
            dismiss: "yaru/device-removed.oga",
            notification: "yaru/message-new-instant.oga",
            undo: "yaru/device-added.oga"
        },
        atlas: {
            click: "ocean/button-pressed.oga",
            tick: "kenney/scroll_001.ogg",
            on: "ocean/power-plug.oga",
            off: "ocean/power-unplug.oga",
            launch: "kenney/open_001.ogg",
            place: "kenney/drop_001.ogg",
            resize: "kenney/maximize_001.ogg",
            confirm: "ocean/completion-success.oga",
            dismiss: "kenney/close_001.ogg",
            notification: "ocean/message-new-instant.oga",
            undo: "kenney/back_001.ogg"
        },
        felt: {
            click: "kenney/click_002.ogg",
            tick: "kenney/scroll_003.ogg",
            on: "kenney/switch_001.ogg",
            off: "kenney/switch_004.ogg",
            launch: "kenney/open_003.ogg",
            place: "kenney/drop_002.ogg",
            resize: "kenney/maximize_003.ogg",
            confirm: "kenney/confirmation_001.ogg",
            dismiss: "kenney/close_003.ogg",
            notification: "kenney/pluck_002.ogg",
            undo: "kenney/back_002.ogg"
        },
        prism: {
            click: "kenney/click_004.ogg",
            tick: "kenney/tick_002.ogg",
            on: "kenney/toggle_001.ogg",
            off: "kenney/toggle_002.ogg",
            launch: "kenney/open_002.ogg",
            place: "kenney/drop_003.ogg",
            resize: "kenney/maximize_002.ogg",
            confirm: "kenney/confirmation_003.ogg",
            dismiss: "kenney/close_002.ogg",
            notification: "kenney/glass_004.ogg",
            undo: "kenney/back_003.ogg"
        }
    })
    readonly property var cues: Object.keys(samples.atlas)
    property double lastTick: 0
    property double lastNotification: 0
    function play(cue, preview = false) {
        const notification = cue === "notification";
        if (!preview && !Prefs.getValue(notification ? "sound.notifications" : "sound.controls")) return;
        const volume = Prefs.getValue("sound.volume");
        if (!volume) return;
        const now = Date.now();
        if (cue === "tick" && now - lastTick < 135) return;
        if (notification && now - lastNotification < 400) return;
        if (cue === "tick") lastTick = now;
        if (notification) lastNotification = now;
        const voice = notification ? chime : cue === "tick" ? navigation : !control.running ? control : alternate;
        if (voice.running) return;
        const file = samples[Prefs.getValue("sound.profile")]?.[cue];
        if (!file) return;
        voice.command = ["pw-play", "--media-role", "Event", "--latency", "15ms", "--volume", String(volume * 0.45),
            Quickshell.shellDir + "/assets/sounds/" + file];
        voice.running = true;
    }
    Process { id: navigation }
    Process { id: control }
    Process { id: alternate }
    Process { id: chime }
}
