// modules/settings/pages/SessionPage.qml — page index 9 of the ten-page
// layout (quick-260821-6z1 Task 2 split, D-05/PD-02). Carries the Idle &
// lock section (five timing rows + Open in editor) moved out of
// ShellBehaviourPage.qml (now retired), byte-identical in behaviour to
// before the split. Every change calls idle-overrides.sh, which owns
// validate -> apply -> verify -> rollback — this page writes nothing
// itself. Task 12 adds Gaming mode, Recording defaults, Power-menu
// behaviour and the two service-status InfoRows.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../common"
import "../../"
import "../../dashboard"
import "../../session"

PageBase {
    id: root

    title: "Session & power"

    SettingsSection {
        visible: Compositor.externalWorkspaces
        title: "Idle & lock"
        icon: "lock_clock"

        InfoRow {
            label: "Idle lock"
            subtext: "Locks after 10 minutes idle or before sleep."
        }
    }

    // ── Idle & lock ──────────────────────────────────────────────────────
    SettingsSection {
        id: idleSection
        visible: !Compositor.externalWorkspaces
        title: "Idle & lock"
        icon: "lock_clock"

        // Plain-text read of the state-dir file, Probe.qml's own
        // `.text()` pattern — never the tracked hypridle.conf.
        FileView {
            id: idleConfFile
            path: Quickshell.env("HOME") + "/.local/state/hypr/idle-overrides.conf"
            watchChanges: true
            printErrors: true
            onFileChanged: reload()
        }

        // The five `timeout = N` values, in the file's own fixed
        // declaration order (bar-idle, dim, lock, display-off, suspend —
        // idle-overrides.sh's `_render()` never reorders them).
        readonly property var timeouts: {
            var text = idleConfFile.text() || "";
            var matches = text.match(/timeout\s*=\s*(\d+)/g) || [];
            return matches.map(function (m) {
                return parseInt(m.replace(/[^\d]/g, ""), 10);
            });
        }
        readonly property int barIdleSec: timeouts.length > 0 ? timeouts[0] : 120
        readonly property int dimSec: timeouts.length > 1 ? timeouts[1] : 300
        readonly property int lockSec: timeouts.length > 2 ? timeouts[2] : 600
        readonly property int displayOffSec: timeouts.length > 3 ? timeouts[3] : 900
        readonly property int suspendSec: timeouts.length > 4 ? timeouts[4] : 1800

        // Bounded minute values (>= 1 minute, comfortably above
        // idle-overrides.sh's own 30s floor) — never a free-text field.
        function _minuteOptions() {
            var mins = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120];
            return mins.map(function (m) {
                return { value: String(m * 60), display: m === 1 ? "1 minute" : m + " minutes" };
            });
        }

        property bool idleApplying: false
        property string applyingKey: ""
        property bool watchdogFired: false

        Timer {
            id: idleApplyWatchdog
            interval: 10000
            onTriggered: {
                if (idleApplyProc.running) {
                    idleSection.watchdogFired = true;
                    idleApplyProc.running = false;
                }
            }
        }

        Process {
            id: idleApplyProc
            running: false
            stderr: StdioCollector {
                id: idleApplyStderr
            }
            onExited: (exitCode, exitStatus) => {
                idleApplyWatchdog.stop();
                idleSection.idleApplying = false;
                idleSection.applyingKey = "";
                if (idleSection.watchdogFired) {
                    idleSection.watchdogFired = false;
                    idleSection.lastError = "idle-overrides.sh did not respond within 10s — it may be stuck; try again";
                } else if (exitCode !== 0) {
                    idleSection.lastError = idleSection._friendlyError(idleApplyStderr.text.trim()) || ("idle-overrides.sh failed (exit " + exitCode + ")");
                    console.warn("SessionPage: " + idleApplyStderr.text.trim());
                } else {
                    idleSection.lastError = "";
                }
            }
        }

        property string lastError: ""

        function _friendlyError(raw) {
            var m = raw.match(/\(got\s+(\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)/);
            if (!m)
                return raw;
            var names = ["dim", "lock", "display-off", "suspend"];
            var labeled = names.map(function (name, i) {
                return name + "=" + Math.round(parseInt(m[i + 1], 10) / 60) + "min";
            }).join(", ");
            return "idle-overrides.sh: ordering violated — need dim < lock < display-off < suspend (" + labeled + ")";
        }

        // Fixed argv — no shell, every element a discrete array entry.
        function applyListener(key, seconds) {
            idleSection.lastError = "";
            idleSection.idleApplying = true;
            idleSection.applyingKey = key;
            idleApplyProc.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/idle-overrides.sh", "--set", key + "=" + seconds];
            idleApplyProc.running = true;
            idleApplyWatchdog.restart();
        }

        SelectRow {
            label: "Bar idle-hide"
            subtext: "Hide the bar after this long with no input"
            model: idleSection._minuteOptions()
            currentValue: idleSection.barIdleSec.toString()
            enabled: !idleSection.idleApplying
            opacity: idleSection.idleApplying ? 0.6 : 1
            busy: idleSection.applyingKey === "bar-idle"
            onSelected: (value) => idleSection.applyListener("bar-idle", value)
        }
        SelectRow {
            label: "Screen dim"
            subtext: "Dim the display and pause the live wallpaper"
            model: idleSection._minuteOptions()
            currentValue: idleSection.dimSec.toString()
            enabled: !idleSection.idleApplying
            opacity: idleSection.idleApplying ? 0.6 : 1
            busy: idleSection.applyingKey === "dim"
            onSelected: (value) => idleSection.applyListener("dim", value)
        }
        SelectRow {
            label: "Lock"
            subtext: "Lock the session"
            model: idleSection._minuteOptions()
            currentValue: idleSection.lockSec.toString()
            enabled: !idleSection.idleApplying
            opacity: idleSection.idleApplying ? 0.6 : 1
            busy: idleSection.applyingKey === "lock"
            onSelected: (value) => idleSection.applyListener("lock", value)
        }
        SelectRow {
            label: "Screen off"
            subtext: "Turn off the display (DPMS)"
            model: idleSection._minuteOptions()
            currentValue: idleSection.displayOffSec.toString()
            enabled: !idleSection.idleApplying
            opacity: idleSection.idleApplying ? 0.6 : 1
            busy: idleSection.applyingKey === "display-off"
            onSelected: (value) => idleSection.applyListener("display-off", value)
        }
        SelectRow {
            label: "Suspend"
            subtext: "Suspend the machine"
            model: idleSection._minuteOptions()
            currentValue: idleSection.suspendSec.toString()
            enabled: !idleSection.idleApplying
            opacity: idleSection.idleApplying ? 0.6 : 1
            busy: idleSection.applyingKey === "suspend"
            onSelected: (value) => idleSection.applyListener("suspend", value)
        }

        ShellText {
            visible: idleSection.lastError.length > 0
            width: parent.width
            wrapMode: Text.WordWrap
            text: idleSection.lastError
            font.pixelSize: Design.settingsFontSub
            color: Colours.error
        }

        function _editorArgv() {
            const editor = Quickshell.env("EDITOR") || "nvim";
            const file = Quickshell.env("HOME") + "/.local/state/hypr/idle-overrides.conf";
            return [AppLaunch.terminalLauncher, "--app-id", "idle-overrides-editor",
                "--title", "Idle & Lock Overrides", "--compact", "--", editor, file];
        }

        // Fixed argv launcher, `Process.startDetached()` (not
        // `running = true`) for the same reason DisplayPage.qml's
        // nwg-displays launcher uses it — `onActivated` closes this
        // window in the same tick, and a `running: true` Process would
        // be torn down mid-launch along with this page.
        Process {
            id: editorProc
            environment: AppLaunch.environment
            command: idleSection._editorArgv()
        }

        NavRow {
            label: "Open in editor"
            subtext: "Edit advanced idle rules"
            helpText: "Opens the idle configuration in your terminal editor."
            onActivated: {
                editorProc.startDetached();
                root.sState.close();
            }
        }
    }

    SettingsSection {
        id: loginScreen
        title: "Login screen"
        icon: "desktop_windows"
        visible: !Compositor.isWeaselway

        readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-greeter"
        property var themeOptions: []
        property string activeTheme: ""
        property bool unavailable: false

        function refresh() {
            if (visible && !loginProbe.running)
                loginProbe.running = true;
        }

        onVisibleChanged: refresh()
        Component.onCompleted: refresh()

        Timer {
            interval: 3000
            running: loginScreen.visible
            repeat: true
            onTriggered: loginScreen.refresh()
        }

        Process {
            id: loginProbe
            command: [loginScreen.helper, "--catalog"]
            stdout: StdioCollector { id: loginOutput }
            onExited: (exitCode) => {
                if (exitCode !== 0) {
                    loginScreen.unavailable = true;
                    return;
                }
                const catalog = JSON.parse(loginOutput.text);
                if (!loginScreen.themeOptions.length)
                    loginScreen.themeOptions = catalog.options;
                loginScreen.activeTheme = catalog.active;
                loginScreen.unavailable = !catalog.available;
            }
        }

        SelectRow {
            label: "Login theme"
            subtext: loginScreen.unavailable
                ? "Qt 6 SDDM is unavailable" : "Applies when the login screen next opens"
            helpText: "Selecting a theme opens a terminal for administrator approval. Qylock downloads its artwork on first use."
            enabled: !loginScreen.unavailable && loginScreen.themeOptions.length > 0
            model: loginScreen.themeOptions
            currentValue: loginScreen.activeTheme
            preferredChoiceWidth: 292
            maximumMenuHeight: 360
            onSelected: (value) => {
                if (value !== loginScreen.activeTheme)
                    AppLaunch.execDetached([AppLaunch.terminalLauncher, "--hold", "--title", "Login theme",
                        "--", loginScreen.helper, "--select", value]);
            }
        }

        NavRow {
            label: "Use this appearance at login"
            subtext: "Apply Atlas to the login screen"
            helpText: "Installs the Atlas SDDM greeter and uses the current wallpaper and accent."
            onActivated: AppLaunch.execDetached([AppLaunch.terminalLauncher, "--hold", "--", loginScreen.helper, "--appearance"])
        }
    }

    // ── Power-menu behaviour (Task 12, D-01 bundle 3) ───────────────────
    SettingsSection {
        title: "Power menu"
        icon: "power_settings_new"

        ToggleRow {
            label: "Warn when busy"
            subtext: "Warn during package installs and updates"
            helpText: "Shows a warning before a power action if a package transaction or download is in progress."
            checked: Prefs.getValue("session.warnWhenBusy")
            onToggled: (value) => Prefs.setValue("session.warnWhenBusy", value)
        }
        SelectRow {
            label: "Default focused action"
            subtext: "First focused power menu action"
            model: PowerActions.actions.map(function (a) { return { value: a.label, display: a.label }; })
            currentValue: Prefs.getValue("session.defaultAction")
            onSelected: (value) => Prefs.setValue("session.defaultAction", value)
        }
    }

    SettingsSection {
        visible: !Compositor.isWeaselway && (Compositor.externalWorkspaces || Compositor.alternateSessionInstalled)
        title: "Compositor"
        icon: "view_quilt"

        NavRow {
            label: "Switch compositor"
            helpText: "Opens the logout confirmation. Select the desired installed compositor at the login screen."
            subtext: "Current session: " + Compositor.sessionName
            icon: "swap_horiz"
            activationSound: ""
            onActivated: Quickshell.execDetached(["qs", "ipc", "call", "power", "showLogout"])
        }
    }

    // ── Gaming mode (Task 12, D-01 bundle 3) — bound to
    //    ToggleState.gamingState, which already watches
    //    ~/.cache/gaming-mode with a FileView (ToggleState.qml/
    //    NotifServer.qml both already read it this way) — no second
    //    reader, no polling `gaming-mode-toggle.sh status` in a timer.
    //    The write is a fixed-argv invocation of the script itself; the
    //    row shows `busy` until the watched file changes, with a
    //    watchdog so a stuck script cannot spin forever. ─────────────────
    SettingsSection {
        id: gamingSection
        visible: !Compositor.externalWorkspaces
        title: "Gaming"
        icon: "sports_esports"

        property bool applying: false

        Timer {
            id: gamingWatchdog
            interval: 5000
            onTriggered: gamingSection.applying = false
        }
        // Clears the busy state the instant the WATCHED file itself
        // changes — not on the script's own exit, since the script forks
        // detached work and the file write is the actual completion
        // signal this row cares about.
        Connections {
            target: ToggleState
            function onGamingStateChanged() {
                gamingSection.applying = false;
                gamingWatchdog.stop();
            }
        }

        Process {
            id: gamingToggleProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/gaming-mode-toggle.sh"]
        }

        ToggleRow {
            label: "Gaming mode"
            subtext: "Pause idle actions and popups while gaming"
            checked: ToggleState.gamingState
            enabled: !gamingSection.applying
            opacity: gamingSection.applying ? 0.6 : 1
            onToggled: (value) => {
                gamingSection.applying = true;
                gamingWatchdog.restart();
                gamingToggleProc.running = true;
            }
        }
    }

    // ── Recording defaults (Task 12, D-01 bundle 3, PD-05) ──────────────
    SettingsSection {
        id: recordingSection
        visible: !Compositor.externalWorkspaces
        title: "Screen recording"
        icon: "videocam"

        property var defaultsValue: ({ fps: 60, codec: "auto", audio: "ask" })
        property string statusValue: "idle"

        function refresh() {
            defaultsProc.running = true;
            statusProc.running = true;
        }

        Process {
            id: defaultsProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/record-toggle.sh", "get-defaults"]
            stdout: StdioCollector { id: defaultsCollector }
            onExited: (code, status) => {
                if (code === 0) {
                    try { recordingSection.defaultsValue = JSON.parse(defaultsCollector.text); } catch (e) {}
                }
            }
        }
        Process {
            id: statusProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/record-toggle.sh", "status"]
            stdout: StdioCollector { id: statusCollector }
            onExited: (code, status) => {
                if (code === 0) {
                    var v = statusCollector.text.trim();
                    if (v.length > 0)
                        recordingSection.statusValue = v;
                }
            }
        }
        Process {
            id: setDefaultProc
            running: false
            onExited: (code, status) => recordingSection.refresh()
        }
        function setDefault(key, value) {
            setDefaultProc.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/record-toggle.sh", "set-default", key, value];
            setDefaultProc.running = true;
        }

        Timer {
            id: recordingStatusPoll
            interval: 3000
            repeat: true
            onTriggered: recordingSection.refresh()
        }
        Component.onCompleted: {
            recordingSection.refresh();
            recordingStatusPoll.start();
        }
        Component.onDestruction: recordingStatusPoll.stop()

        SelectRow {
            label: "Recording fps"
            subtext: "Frame rate for new recordings"
            model: [24, 30, 60, 120].map(function (v) { return { value: String(v), display: String(v) }; })
            currentValue: String(recordingSection.defaultsValue.fps || 60)
            onSelected: (value) => recordingSection.setDefault("fps", value)
        }
        SelectRow {
            label: "Recording codec"
            helpText: "Auto lets the recorder choose. Select a codec to override it for new recordings when your hardware supports it."
            subtext: "Video codec for new recordings"
            model: [
                { value: "auto", display: "Auto" },
                { value: "h264", display: "H.264" },
                { value: "hevc", display: "HEVC" },
                { value: "av1", display: "AV1" },
                { value: "vp8", display: "VP8" },
                { value: "vp9", display: "VP9" }
            ]
            currentValue: recordingSection.defaultsValue.codec || "auto"
            onSelected: (value) => recordingSection.setDefault("codec", value)
        }
        SelectRow {
            label: "Recording audio"
            subtext: "Audio source for new recordings"
            helpText: "Choose Ask to pick audio when recording starts. Desktop audio captures system playback. Desktop + mic adds the microphone."
            model: [
                { value: "ask", display: "Ask every time" },
                { value: "silent", display: "Silent (no audio)" },
                { value: "desktop", display: "Desktop audio" },
                { value: "desktop+mic", display: "Desktop + mic" }
            ]
            currentValue: recordingSection.defaultsValue.audio || "ask"
            onSelected: (value) => recordingSection.setDefault("audio", value)
        }
        InfoRow {
            label: "Recording status"
            subtext: recordingSection.statusValue === "recording" ? "Currently recording" : "Idle — not recording"
        }
    }

    // ── Service status (Task 12, D-01 bundle 3) — read-only: this page
    //    reports service state, it does not start or stop anything. ─────
    SettingsSection {
        id: servicesSection
        title: "Services"
        icon: "dns"

        property string quickshellStatus: "unknown"
        property string watchdogStatus: "unknown"

        // Operator fix wave finding 4: plain-English status words instead
        // of raw `systemctl is-active` output ("active"/"inactive"/
        // "failed"/etc.) — the row is read-only either way, this only
        // changes what it says.
        function _humanStatus(raw) {
            if (raw === "active")
                return "Running";
            if (raw === "inactive")
                return "Not running";
            if (raw === "failed")
                return "Failed to start";
            return raw.length > 0 ? raw : "Unknown";
        }

        Process {
            id: quickshellStatusProc
            running: false
            command: ["systemctl", "--user", "is-active", "quickshell.service"]
            stdout: StdioCollector { id: quickshellStatusCollector }
            onExited: (code, status) => {
                var v = quickshellStatusCollector.text.trim();
                if (v.length > 0)
                    servicesSection.quickshellStatus = v;
            }
            Component.onCompleted: running = true
        }
        Process {
            id: watchdogStatusProc
            running: false
            command: ["systemctl", "--user", "is-active", "quickshell-bar-watchdog.service"]
            stdout: StdioCollector { id: watchdogStatusCollector }
            onExited: (code, status) => {
                var v = watchdogStatusCollector.text.trim();
                if (v.length > 0)
                    servicesSection.watchdogStatus = v;
            }
            Component.onCompleted: running = !Compositor.externalWorkspaces
        }

        InfoRow {
            label: "Shell service"
            subtext: servicesSection._humanStatus(servicesSection.quickshellStatus) + " (quickshell.service)"
        }
        InfoRow {
            visible: !Compositor.externalWorkspaces
            label: "Bar watchdog"
            subtext: servicesSection._humanStatus(servicesSection.watchdogStatus) + " (quickshell-bar-watchdog.service)"
        }
    }}
