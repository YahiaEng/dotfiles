pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    readonly property var session: Prefs.getValue("focus.session") || {}
    readonly property bool active: !!(session.deadline || session.remainder)
    readonly property bool paused: !!session.remainder
    readonly property bool quiet: active && Prefs.getValue("focus.quiet") === true
    property double now: Date.now()
    readonly property int seconds: Math.max(0, Math.ceil((paused ? session.remainder : session.deadline - now) / 1000) || 0)
    // Sessions saved before the hourglass tracked only a deadline or remainder.
    readonly property double durationMs: session.duration || Math.max(25 * 60000, seconds * 1000)
    readonly property real remainingFraction: Math.min(1, seconds * 1000 / durationMs)
    readonly property string display: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    function start(ms) {
        if (active || !Number.isFinite(ms) || ms <= 0 || ms > 86400000) return;
        now = Date.now();
        Prefs.setValue("focus.session", {deadline: now + ms, duration: ms});
    }
    function finish() { return Prefs.setValue("focus.session", {}); }
    function tick() {
        now = Date.now();
        if (session.deadline && session.deadline <= now && finish())
            Quickshell.execDetached(["notify-send", "-a", "Atlas Focus", "Focus session complete"]);
    }
    function togglePause() {
        tick();
        if (!active) return;
        Prefs.setValue("focus.session", paused ? {deadline: now + session.remainder, duration: durationMs} :
            {remainder: Math.max(1, session.deadline - now), duration: durationMs});
    }
    onSessionChanged: if (session.deadline) Qt.callLater(root.tick)
    Timer { interval: 1000; running: !!root.session.deadline; repeat: true; onTriggered: root.tick() }
}
