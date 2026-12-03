import QtQml
import QtQml.Models

// SDDM authenticates using its original model index, including hidden rows.
Instantiator {
    id: source
    model: sessionModel
    delegate: QtObject {
        required property string file
        readonly property string filename: file.split("/").pop()
        required property string name
    }
    property var choices: []
    property string selectedFile: ""
    property int preferredIndex: -1
    readonly property var managed: ({
        "hyprland-uwsm.desktop": ["Hyprland", "hyprland.desktop"],
        "mango-atlas.desktop": ["Mango", "mango.desktop"],
        "niri-dotfiles.desktop": ["Niri", "niri.desktop"],
        "umbriel-atlas.desktop": ["Umbriel", "umbriel.desktop"]
    })
    function refresh() {
        const replacements = new Map();
        for (let i = 0; i < count; ++i) {
            const row = objectAt(i);
            if (row && managed[row.filename])
                replacements.set(managed[row.filename][1], row.filename);
        }
        const last = sessionModel.lastIndex >= 0 && sessionModel.lastIndex < count
                   ? objectAt(sessionModel.lastIndex) : null;
        const preferred = selectedFile || (last ? last.filename : "");
        const rows = [];
        for (let i = 0; i < count; ++i) {
            const row = objectAt(i);
            if (row && !replacements.has(row.filename))
                rows.push({label: managed[row.filename]?.[0] || row.name, file: row.filename, sessionIndex: i});
        }
        choices = rows;
        preferredIndex = rows.findIndex(row => row.file === (replacements.get(preferred) || preferred));
        if (preferredIndex < 0 && rows.length) preferredIndex = 0;
    }
    onObjectAdded: Qt.callLater(refresh)
    onObjectRemoved: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)
}
