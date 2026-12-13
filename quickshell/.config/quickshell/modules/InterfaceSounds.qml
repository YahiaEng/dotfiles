pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: sounds
    readonly property var profiles: [
        {value: "windows", display: "Windows"},
        {value: "macos", display: "macOS"},
        {value: "atlas", display: "KDE Ocean"},
        {value: "pixel", display: "Pixel Quest"},
        {value: "home-computer", display: "Home Computer"},
        {value: "paper", display: "Paper"},
        {value: "felt", display: "Kenney · Tactile"},
        {value: "oxygen", display: "KDE Oxygen"},
        {value: "yaru", display: "Ubuntu Yaru"},
        {value: "prism", display: "Kenney · Glass"}
    ].filter(p => (AppearanceStyle.manifest.sounds || ["atlas", "felt", "prism", "oxygen", "yaru"]).includes(p.value))
    FileView {
        id: mapping
        path: Quickshell.shellDir + "/assets/sounds/cues.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var samples: {
        try { return JSON.parse(mapping.text()); } catch (_) { return {}; }
    }
    readonly property var cues: Object.keys(samples.atlas || {})
    property double lastTick: 0
    property double lastNotification: 0
    function play(cue, preview = false, profile = AppearanceStyle.sound) {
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
        const file = samples[profile]?.[cue];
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
