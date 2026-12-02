import QtQuick
import Quickshell
import "../"
import "../common"
import "../../"

PageBase {
    id: page

    property bool showOutputs: false

    SettingsSection {
        visible: page.showOutputs
        title: "Connected displays"
        icon: "desktop_windows"

        Repeater {
            model: Quickshell.screens
            InfoRow {
                required property var modelData
                label: modelData.name
                subtext: modelData.width + " × " + modelData.height + " logical pixels"
            }
        }
    }

    SettingsSection {
        title: "Niri configuration"
        icon: "tune"

        NavRow {
            label: "Edit Niri settings"
            subtext: "Open ~/.config/niri-local.kdl in Neovim. Niri reloads valid changes when saved."
            icon: "edit"
            onActivated: AppLaunch.execDetached(["uwsm", "app", "--", "kitty", "-e", "nvim",
                Quickshell.env("HOME") + "/.config/niri-local.kdl"])
        }
    }
}
