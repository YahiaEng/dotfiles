import QtQuick
import Quickshell
import Quickshell.Io
import "../common"

SettingsSection {
    id: controls
    title: "Device and stream controls"
    icon: "tune"

    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-audio-controls.py"
    property var snapshot: ({})
    property string status: ""
    property string mode: "sinks"
    property string selectedKey: ""
    property bool showAll: false
    property bool linked: true
    property bool showFormats: false
    property bool showUnavailableProfiles: true
    property var queue: []
    readonly property bool recording: mode === "source-outputs"
    readonly property bool stream: mode === "sink-inputs" || recording
    readonly property bool device: mode === "sinks" || mode === "sources"
    readonly property bool card: mode === "cards"
    readonly property string kind: ({ sinks: "sink", sources: "source", "sink-inputs": "sink-input",
        "source-outputs": "source-output", cards: "card" })[mode]
    readonly property var entries: (snapshot[mode] ?? []).filter(entry =>
        showAll || (mode === "sources" ? !entry.name.endsWith(".monitor")
            : stream ? !["event", "abstract"].includes(entry.properties?.["media.role"]) : true))
    readonly property var entry: entries.find(value => keyFor(value) === selectedKey) ?? entries[0] ?? null
    readonly property var ports: entry?.ports ?? []
    readonly property var profiles: entry?.profiles ?? []
    readonly property var profileOptions: options(profiles)
    readonly property var channels: Object.entries(entry?.volume ?? {})
    readonly property var volumes: channels.map(channel => Number(channel[1].value))
    readonly property var targetDevices: snapshot[recording ? "sources" : "sinks"] ?? []
    readonly property var portCard: (snapshot.cards ?? []).find(card => card.index === entry?.card)
    readonly property var activePort: options(portCard?.ports ?? ports).find(port => port.value === selectedPort)
    readonly property string selectedPort: typeof entry?.active_port === "string" ? entry.active_port : entry?.active_port?.name ?? ""
    readonly property string selectedProfile: typeof entry?.active_profile === "string" ? entry.active_profile : entry?.active_profile?.name ?? ""
    readonly property var encodings: ["pcm", "ac3-iec61937", "eac3-iec61937", "mpeg-iec61937", "dts-iec61937",
        "mpeg2-aac-iec61937", "truehd-iec61937", "dtshd-iec61937"]

    function keyFor(value) { return String(stream ? value.index : value.name ?? value.index); }
    function labelFor(value) {
        return value.description || value.properties?.["application.name"] || value.properties?.["media.name"] || keyFor(value);
    }
    function options(items) {
        return Array.isArray(items)
            ? items.map(item => ({ value: item.name, display: item.description ?? item.name, info: item }))
            : Object.entries(items).map(([name, item]) => ({ value: name, display: item.description ?? name, info: item }));
    }
    function unavailable(profile) {
        return profile.available === false || profile.available === "no";
    }
    function dispatch(args) {
        // Coalesce continuous slider updates for the same object locally.
        const key = args.slice(0, 2).join("\n");
        const pending = queue.filter(item => item.key !== key);
        pending.push({key, args});
        queue = pending;
        runNext();
    }
    function runNext() {
        if (mutation.running || !queue.length) return;
        const args = queue[0].args;
        mutation.command = args[0] === "stop" ? ["python3", helper, ...args] : ["pactl", ...args];
        queue = queue.slice(1);
        mutation.running = true;
    }
    function setVolume(channel, value) {
        if (!entry) return;
        const volume = Math.round(value * 655.36);
        const args = linked ? [volume] : volumes.map((existing, index) => index === channel ? volume : existing);
        dispatch(["set-" + kind + "-volume", keyFor(entry), ...args.map(String)]);
    }
    function activeFormats() {
        return (entry?.formats ?? []).map(format => String(format).split(",")[0].trim());
    }
    function setFormat(format, enabled) {
        const selected = activeFormats().filter(value => value !== format);
        if (enabled) selected.push(format);
        dispatch(["set-sink-formats", String(entry.index), selected.join(";")]);
    }

    Process {
        id: query
        command: ["python3", controls.helper]
        stdout: StdioCollector { id: stateOutput }
        stderr: StdioCollector { id: stateError }
        onExited: code => {
            if (code !== 0) {
                controls.status = stateError.text.trim() || "The audio server is unavailable.";
                return;
            }
            try {
                controls.snapshot = JSON.parse(stateOutput.text);
                if (!mutation.running && !controls.queue.length) controls.status = "";
            } catch (error) { controls.status = String(error); }
        }
    }
    Process {
        id: subscription
        running: controls.visible
        command: ["pactl", "subscribe"]
        stdout: SplitParser { onRead: refresh.restart() }
    }
    Process {
        id: mutation
        stderr: StdioCollector { id: mutationError }
        onExited: code => {
            controls.status = code ? mutationError.text.trim() || "The audio server rejected the change." : "";
            Qt.callLater(controls.runNext);
            if (!code) refresh.restart();
        }
    }
    Timer {
        id: refresh
        interval: 240
        onTriggered: if (controls.visible && !query.running && !mutation.running) query.running = true
    }
    onVisibleChanged: if (visible) refresh.restart()
    Component.onCompleted: if (visible) refresh.restart()

    SelectRow {
        label: "Audio view"
        helpText: "Playback and Recording control individual apps. Output and Input devices handle hardware and virtual devices. Configuration manages sound-card profiles."
        model: [
            {value: "sinks", display: "Output devices"}, {value: "sources", display: "Input devices"},
            {value: "sink-inputs", display: "Playback"}, {value: "source-outputs", display: "Recording"},
            {value: "cards", display: "Configuration"}
        ]
        currentValue: controls.mode
        onSelected: value => { controls.mode = value; controls.selectedKey = ""; controls.linked = true; }
    }
    ToggleRow {
        label: controls.stream ? "Show system streams" : "Show monitor inputs"
        visible: controls.stream || controls.mode === "sources"
        checked: controls.showAll
        onToggled: value => controls.showAll = value
    }
    InfoRow {
        label: "Audio server"
        subtext: controls.status || "No matching devices or streams"
        visible: !!controls.status || !controls.entry
    }
    SelectRow {
        label: controls.stream ? "Stream" : controls.card ? "Sound card" : "Device"
        visible: !!controls.entry
        model: controls.entries.map(value => ({value: controls.keyFor(value), display: controls.labelFor(value)}))
        currentValue: controls.entry ? controls.keyFor(controls.entry) : ""
        onSelected: value => { controls.selectedKey = value; controls.linked = true; }
    }
    SelectRow {
        label: "Profile"
        helpText: "Enables the card's inputs and outputs. For Bluetooth headphones, high-fidelity playback and headset microphone modes typically use different profiles."
        visible: controls.card && !!controls.entry && model.length > 0
        model: controls.profileOptions.filter(profile => controls.showUnavailableProfiles
            || profile.value === controls.selectedProfile || !controls.unavailable(profile.info))
        currentValue: controls.selectedProfile
        onSelected: value => controls.dispatch(["set-card-profile", controls.entry.name, value])
    }
    ToggleRow {
        label: "Show unavailable profiles"
        visible: controls.card && controls.profileOptions.some(profile => controls.unavailable(profile.info))
        checked: controls.showUnavailableProfiles
        onToggled: value => controls.showUnavailableProfiles = value
    }
    ToggleRow {
        label: "Lock card profile"
        helpText: "Keeps the current profile when the server would normally switch it automatically."
        visible: controls.card && typeof controls.entry?.profile_lock === "boolean"
        checked: controls.entry?.profile_lock === true
        onToggled: value => controls.dispatch(["send-message", "/card/" + controls.entry.name, "set-profile-sticky", String(value)])
    }
    SelectRow {
        label: "Bluetooth codec"
        helpText: "Changes the audio encoding used with this Bluetooth device. Available codecs depend on the device and the active profile."
        visible: controls.card && model.length > 0
        model: Array.isArray(controls.entry?.codecs) ? controls.entry.codecs.map(codec =>
            ({value: codec.name, display: codec.description ?? codec.name})) : []
        currentValue: controls.entry?.codec ?? ""
        onSelected: value => controls.dispatch(["send-message", "/card/" + controls.entry.name + "/bluez", "switch-codec", JSON.stringify(value)])
    }
    SelectRow {
        label: "Port"
        visible: controls.device && !!controls.entry && model.length > 0
        model: controls.options(controls.ports)
        currentValue: controls.selectedPort
        onSelected: value => controls.dispatch(["set-" + controls.kind + "-port", controls.keyFor(controls.entry), value])
    }
    TextRow {
        label: "Port latency offset"
        helpText: "Compensates for a port's delay using a positive or negative offset in milliseconds."
        subtext: "Milliseconds"
        visible: controls.device && !!controls.activePort && !!controls.portCard
        text: String((controls.activePort?.info?.latency_offset ?? 0) / 1000)
        onCommitted: value => {
            const ms = Number(value);
            if (!value.trim() || !Number.isFinite(ms) || Math.abs(ms) > 5000) {
                controls.status = "Enter a latency offset between −5000 and 5000 milliseconds.";
                return;
            }
            controls.dispatch(["set-port-latency-offset", controls.portCard.name,
                controls.selectedPort, String(Math.round(ms * 1000))]);
        }
    }
    NavRow {
        label: "Set as default"
        helpText: "Selects the device the audio server uses for new streams. Change the route of an active stream in Playback or Recording."
        visible: controls.device && !!controls.entry
        subtext: controls.entry?.name === controls.snapshot["default-" + controls.kind] ? "Current default" : ""
        onActivated: controls.dispatch(["set-default-" + controls.kind, controls.keyFor(controls.entry)])
    }
    SelectRow {
        label: controls.recording ? "Recording source" : "Playback output"
        visible: controls.stream && !!controls.entry
        model: controls.targetDevices.map(value => ({value: String(value.index), display: controls.labelFor(value)}))
        currentValue: String(controls.recording ? controls.entry?.source ?? "" : controls.entry?.sink ?? "")
        onSelected: value => controls.dispatch(["move-" + controls.kind, controls.keyFor(controls.entry), value])
    }
    ToggleRow {
        label: "Mute"
        visible: !!controls.entry && !controls.card && typeof controls.entry.mute === "boolean"
        checked: controls.entry?.mute === true
        onToggled: value => controls.dispatch(["set-" + controls.kind + "-mute", controls.keyFor(controls.entry), value ? "1" : "0"])
    }
    NavRow {
        label: "End selected stream"
        helpText: "Stops the selected audio stream. The application can start another one."
        visible: controls.stream && !!controls.entry
        onActivated: controls.dispatch(["stop", controls.kind, controls.keyFor(controls.entry)])
    }
    ToggleRow {
        label: "Link channels"
        helpText: "Adjusts the channels together. Turn off to set left and right levels independently."
        visible: controls.channels.length > 1
        checked: controls.linked
        onToggled: value => controls.linked = value
    }
    Repeater {
        model: controls.linked ? controls.channels.slice(0, 1) : controls.channels
        SliderRow {
            required property var modelData
            required property int index
            label: controls.linked ? "Volume (%)" : modelData[0].replace(/-/g, " ") + " (%)"
            from: 0
            to: 153
            stepSize: 1
            value: controls.linked ? Math.max(...controls.volumes) / 655.36 : modelData[1].value / 655.36
            onMoved: value => controls.setVolume(index, value)
        }
    }
    ToggleRow {
        label: "Show output formats"
        helpText: "Choose formats this output advertises to applications. Available formats depend on the audio server and device."
        visible: controls.mode === "sinks" && Array.isArray(controls.entry?.formats)
        checked: controls.showFormats
        onToggled: value => controls.showFormats = value
    }
    Repeater {
        model: controls.showFormats && controls.mode === "sinks" && Array.isArray(controls.entry?.formats) ? controls.encodings : []
        ToggleRow {
            required property string modelData
            label: modelData.toUpperCase()
            subtext: "Accepted output format"
            checked: controls.activeFormats().includes(modelData)
            onToggled: value => controls.setFormat(modelData, value)
        }
    }
}
