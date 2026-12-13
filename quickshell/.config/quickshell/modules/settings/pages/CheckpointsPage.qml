import QtQuick
import ".."
import "../common"

PageBase {
    id: root
    title: "System checkpoints"
    property string armed: ""
    readonly property var backend: CheckpointBackend

    function describe(id) {
        const date = new Date(Date.UTC(+id.slice(0, 4), +id.slice(4, 6) - 1, +id.slice(6, 8),
                                       +id.slice(9, 11), +id.slice(11, 13), +id.slice(13, 15)));
        const kind = id.split("-")[1];
        return date.toLocaleString(Qt.locale(), Locale.ShortFormat) + " · " +
               (kind === "baseline" ? "Protected baseline" : kind === "packages" ? "Before package changes" : "Manual");
    }

    Component.onCompleted: backend.refresh()
    Timer {
        interval: 5000
        running: root.visible && !root.backend.busy
        repeat: true
        onTriggered: root.backend.refresh()
    }
    Connections {
        target: root.backend
        function onCatalogChanged() { root.sState.focusRowsInvalidated(); }
    }
    Binding {
        target: root.sState
        property: "externalDialogOpen"
        value: root.backend.busy
        restoreMode: Binding.RestoreBindingOrValue
    }

    SettingsSection {
        title: "Protection"
        icon: "restore"

        InfoRow {
            label: "Checkpoint status"
            subtext: root.backend.message || (root.backend.busy ? "Applying checkpoint action…" :
                !root.backend.available ? "To enable protection, run ./system/install-checkpoints from the dotfiles checkout." :
                root.backend.catalog.pending ? "Restore scheduled for the next system boot · " + root.describe(root.backend.catalog.pending) :
                "Pacman saves a checkpoint before each package transaction. The protected baseline and newest checkpoint are kept.")
        }
        NavRow {
            label: "Create checkpoint"
            icon: "add_circle"
            subtext: "Snapshot the system and boot files"
            helpText: "Includes system configuration and the package database. Home directories and application databases stay outside the snapshot."
            enabled: root.backend.available && !root.backend.busy
            onActivated: root.backend.apply(["manual"])
        }
        SelectRow {
            label: "Keep checkpoints for"
            icon: "calendar_month"
            subtext: "Daily cleanup removes expired checkpoints"
            enabled: root.backend.available && !root.backend.busy
            model: [1, 3, 7, 14, 30, 60, 90, 180, 365].map(d => ({value: String(d), display: d + (d === 1 ? " day" : " days")}))
            currentValue: String(root.backend.catalog.days)
            onSelected: value => root.backend.apply(["retention", value])
        }
    }

    SettingsSection {
        title: "Restore"
        icon: "history"
        InfoRow {
            label: "What gets restored"
            subtext: "Replaces system files at the next boot."
            helpText: "A restore rolls back system software, configuration, boot files and the package database. Later changes to those locations are removed. Home directories and application databases stay at their current versions."
        }
        NavRow {
            label: "Cancel scheduled restore"
            icon: "cancel"
            visible: !!root.backend.catalog.pending
            enabled: !root.backend.busy
            onActivated: root.backend.apply(["cancel"])
        }
        Repeater {
            model: root.backend.catalog.checkpoints.slice().reverse()
            NavRow {
                required property string modelData
                indexLabel: "Restore checkpoint"
                label: root.armed === modelData ? "Confirm restore at next boot" : root.describe(modelData)
                subtext: modelData
                icon: root.armed === modelData ? "warning" : "restore"
                enabled: !root.backend.busy && !root.backend.catalog.pending
                onActivated: {
                    if (root.armed === modelData) {
                        root.armed = "";
                        root.backend.apply(["schedule", modelData]);
                    } else {
                        root.armed = modelData;
                    }
                }
            }
        }
    }
}
