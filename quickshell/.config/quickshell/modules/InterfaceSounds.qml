pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: sounds
    readonly property var profiles: [
        {value: "atlas", display: "Atlas · electronic"},
        {value: "felt", display: "Felt · soft percussion"},
        {value: "prism", display: "Prism · tuned glass"}
    ]
    readonly property var cues: ["click", "tick", "on", "off", "launch", "place", "resize", "confirm", "dismiss", "notification"]
    property int clickIndex: 0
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
        const voice = notification ? chime : cue === "tick" ? navigation : control;
        if (voice.running) return;
        const profile = Prefs.getValue("sound.profile");
        const sample = cue === "click" ? ["click", "tap", "touch"][clickIndex++ % 3] : cue;
        const directory = profile === "atlas" ? "" : profile + "/";
        voice.command = ["pw-play", "--media-role", "Event", "--latency", "15ms", "--volume", String(volume),
            Quickshell.shellDir + "/assets/sounds/" + directory + sample + ".wav"];
        voice.running = true;
    }
    Process { id: navigation }
    Process { id: control }
    Process { id: chime }
}
