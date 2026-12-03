pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: sounds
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
        voice.command = ["pw-play", "--media-role", "Event", "--latency", "15ms", "--volume", String(volume),
            Quickshell.shellDir + "/assets/sounds/" + cue + ".wav"];
        voice.running = true;
    }
    Process { id: navigation }
    Process { id: control }
    Process { id: chime }
}
