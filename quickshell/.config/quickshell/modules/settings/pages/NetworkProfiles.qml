import QtQuick
import Quickshell
import Quickshell.Io
import "../common"

SettingsSection {
    id: profiles
    title: "Saved connections"
    icon: "lan"

    property bool fullEditorAvailable: false
    signal openEditor(string profileId)

    property var connections: []
    property string selectedId: ""
    property string fieldName: ""
    property var fields: []
    property string profileType: "ethernet"
    property string profileName: ""
    property string ssid: ""
    property string message: ""
    property string deleteId: ""
    readonly property var selected: connections.find(connection => connection.id === selectedId) ?? connections[0] ?? null
    readonly property var field: fields.find(item => item.value === fieldName) ?? fields[0] ?? null

    function splitEscaped(line) {
        const parts = [""];
        let escaped = false;
        for (const char of line) {
            if (escaped) {
                parts[parts.length - 1] += char;
                escaped = false;
            } else if (char === "\\") {
                escaped = true;
            } else if (char === ":") {
                parts.push("");
            } else {
                parts[parts.length - 1] += char;
            }
        }
        return parts;
    }
    function reload() {
        if (!list.running) list.running = true;
    }
    function readProfile() {
        if (detail.running || !selected) return;
        detail.profileId = selected.id;
        detail.running = true;
    }
    function run(args) {
        if (action.running) return;
        message = "";
        action.command = ["nmcli", "--wait", "15", "connection", ...args];
        action.running = true;
    }
    function saveValue(value) {
        if (selected && field)
            run(["modify", "uuid", selected.id, field.value, value]);
    }
    function createProfile() {
        const args = ["add", "type", profileType, "con-name", profileName.trim(), "ifname", "*"];
        if (profileType === "wifi") args.push("ssid", ssid);
        run(args);
    }
    onVisibleChanged: if (visible) reload()
    onSelectedChanged: {
        deleteId = "";
        if (detail.profileId !== selected?.id) {
            fields = [];
            fieldName = "";
        }
        readProfile();
    }
    Component.onCompleted: if (visible) reload()

    Process {
        id: changes
        running: profiles.visible
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: refresh.restart() }
    }
    Timer { id: refresh; interval: 450; onTriggered: profiles.reload() }
    Process {
        id: list
        command: ["nmcli", "--terse", "--escape", "yes", "--fields", "UUID,NAME,TYPE,DEVICE", "connection", "show"]
        stdout: StdioCollector { id: rows }
        stderr: StdioCollector { id: listError }
        onExited: code => {
            if (code) {
                profiles.connections = [];
                profiles.message = listError.text.trim() || "NetworkManager is unavailable.";
                return;
            }
            profiles.connections = rows.text.split("\n").filter(line => !!line)
                .map(line => profiles.splitEscaped(line)).filter(row => row.length === 4)
                .map(row => ({id: row[0], name: row[1], type: row[2], device: row[3] === "--" ? "" : row[3]}));
            profiles.readProfile();
        }
    }
    Process {
        id: detail
        property string profileId: ""
        command: ["nmcli", "--mode", "multiline", "--fields", "profile", "connection", "show", "uuid", profileId]
        stdout: StdioCollector { id: profileData }
        stderr: StdioCollector { id: detailError }
        onExited: code => {
            if (profileId !== profiles.selected?.id) {
                Qt.callLater(profiles.readProfile);
                return;
            }
            if (code) {
                profiles.message = detailError.text.trim();
                return;
            }
            profiles.fields = profileData.text.split("\n").map(line => {
                const separator = line.indexOf(":");
                if (separator <= 0) return null;
                const key = line.slice(0, separator);
                // Keep authentication and VPN secrets in the system editor and its secret agent.
                if (!/^[\w-]+\.[\w-]+$/.test(key) || /secret|password|psk|key|pin|credential/i.test(key)
                    || key.startsWith("vpn.") || key === "connection.uuid") return null;
                const value = line.slice(separator + 1).trim();
                return {value: key, display: key, setting: value === "--" ? "" : value};
            }).filter(Boolean);
        }
    }
    Process {
        id: action
        stderr: StdioCollector { id: actionError }
        onExited: code => {
            profiles.message = code ? actionError.text.trim() || "NetworkManager rejected the change." : "";
            profiles.deleteId = "";
            profiles.reload();
        }
    }

    InfoRow {
        label: "NetworkManager"
        visible: !!profiles.message || profiles.connections.length === 0
        subtext: profiles.message || "No saved connections"
    }
    SelectRow {
        label: "Profile"
        visible: !!profiles.selected
        model: profiles.connections.map(connection => ({value: connection.id, display: connection.name + " · " + connection.type}))
        currentValue: profiles.selected?.id ?? ""
        onSelected: value => profiles.selectedId = value
    }
    NavRow {
        label: profiles.selected?.device ? "Disconnect profile" : "Activate profile"
        visible: !!profiles.selected
        subtext: profiles.selected?.device ? "Active on " + profiles.selected.device : ""
        enabled: !action.running
        onActivated: profiles.run([profiles.selected.device ? "down" : "up", "uuid", profiles.selected.id])
    }
    NavRow {
        label: "Duplicate profile"
        visible: !!profiles.selected
        enabled: !action.running
        onActivated: profiles.run(["clone", "uuid", profiles.selected.id, profiles.selected.name + " (copy)"])
    }
    NavRow {
        label: "Remove saved connection"
        visible: !!profiles.selected
        enabled: !action.running
        subtext: profiles.deleteId === profiles.selected?.id ? "Select again to remove this profile" : ""
        onActivated: {
            if (profiles.deleteId === profiles.selected.id)
                profiles.run(["delete", "uuid", profiles.selected.id]);
            else profiles.deleteId = profiles.selected.id;
        }
    }
    SelectRow {
        label: "Profile property"
        visible: profiles.fields.length > 0
        subtext: "Addressing, routes and connection rules"
        helpText: "Opens the saved connection in the system editor for IP, routing and device options."
        model: profiles.fields
        currentValue: profiles.field?.value ?? ""
        onSelected: value => profiles.fieldName = value
    }
    TextRow {
        label: "Property value"
        visible: !!profiles.field
        editable: !action.running
        text: profiles.field?.setting ?? ""
        onCommitted: value => profiles.saveValue(value)
    }
    NavRow {
        label: "Edit with NetworkManager"
        visible: !!profiles.selected && profiles.fullEditorAvailable
        onActivated: profiles.openEditor(profiles.selected.id)
    }
    SelectRow {
        label: "New connection type"
        model: ["ethernet", "wifi", "bridge", "bond", "dummy", "wireguard"].map(value => ({value, display: value}))
        currentValue: profiles.profileType
        onSelected: value => profiles.profileType = value
    }
    TextRow {
        label: "New connection name"
        text: profiles.profileName
        onCommitted: value => profiles.profileName = value
    }
    TextRow {
        label: "Wi-Fi network name"
        visible: profiles.profileType === "wifi"
        text: profiles.ssid
        onCommitted: value => profiles.ssid = value
    }
    NavRow {
        label: "Create profile"
        enabled: !!profiles.profileName.trim() && (profiles.profileType !== "wifi" || !!profiles.ssid) && !action.running
        onActivated: profiles.createProfile()
    }
}
