import QtQuick
import Quickshell
import "../"
import "../common"
import "../../"

PageBase {
    id: page

    property bool showOutputs: false

    SettingsSection {
        title: "Animation"
        visible: Compositor.isNiri && page.title === "Window manager"
        icon: "tune"
        SelectRow {
            label: "Animation style"
            subtext: "Workspace travel, scrolling, window opening and tile resizing"
            model: [{value: "serpantinum", display: "Serpantinum"}, {value: "smooth", display: "Smooth"}, {value: "elastic", display: "Elastic"}]
            currentValue: Motion.motionStyle
            onSelected: value => AppLaunch.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/motion-switch.sh", value])
        }
    }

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
        title: Compositor.sessionName + " configuration"
        icon: "tune"

        NavRow {
            label: "Edit " + Compositor.sessionName + " settings"
            subtext: "Open the current compositor configuration in Neovim"
            icon: "edit"
            onActivated: AppLaunch.execDetached(["uwsm", "app", "--", "kitty", "-e", "nvim",
                Quickshell.env("HOME") + (Compositor.isMango ? "/.config/mango/config.conf" : Compositor.isUmbriel ? "/.config/umbriel/config.toml" : "/.config/niri-local.kdl")])
        }
    }
}
