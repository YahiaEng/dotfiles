import QtQuick
import Quickshell
import Quickshell.Io
import "../"
import "../common"
import "../../"

PageBase {
    id: page

    property bool showOutputs: false

    readonly property bool windowManager: title === "Window manager"
    property var layout: ({})
    property string layoutError: ""
    function configure(setting, value) {
        const args = [Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-window-layout",
                      Compositor.sessionName.toLowerCase()];
        if (setting) args.push(setting, value);
        layoutProcess.command = args;
        layoutProcess.running = true;
    }
    Component.onCompleted: if (windowManager) configure()
    Process {
        id: layoutProcess
        stdout: StdioCollector { id: result }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) { page.layoutError = errors.text.trim(); return; }
            try {
                page.layout = JSON.parse(result.text);
                page.layoutError = "";
            } catch (err) { page.layoutError = String(err); }
        }
    }
    SettingsSection {
        visible: page.windowManager
        title: "Tiled windows"
        icon: "grid_view"
        enabled: !layoutProcess.running
        SelectRow {
            label: "Window spacing"
            subtext: "Clearance between tiled windows and the reserved bar or rail"
            model: [{value:"compact", display:"Compact · 12 px"}, {value:"atlas", display:"Atlas · 20 px"},
                    {value:"spacious", display:"Spacious · 28 px"}]
            currentValue: page.layout.spacing ?? "atlas"
            onSelected: value => page.configure("spacing", value)
        }
        ToggleRow {
            label: "Window borders"
            subtext: "Draw a two-pixel outline around tiled windows"
            checked: page.layout.borders === "on"
            onToggled: value => page.configure("borders", value ? "on" : "off")
        }
    }
    SettingsSection {
        visible: page.windowManager
        title: "Workspace navigation"
        icon: "view_carousel"
        SelectRow {
            label: "Animation speed"
            subtext: "Window movement and workspace transitions"
            enabled: !layoutProcess.running
            model: [{value:"quick", display:"Quick"}, {value:"standard", display:"Standard"},
                    {value:"relaxed", display:"Relaxed"}]
            currentValue: page.layout.speed ?? "quick"
            onSelected: value => page.configure("speed", value)
        }
        NavRow {
            label: "Workspace overview"
            subtext: "Super+Tab · Switch workspaces or focus an open window"
            icon: "grid_view"
            onActivated: Quickshell.execDetached(["qs", "ipc", "call", "overview", "toggle"])
        }
        InfoRow { visible: page.layoutError !== ""; label: "Layout settings"; subtext: page.layoutError }
    }

    SettingsSection {
        title: "Animation"
        visible: Compositor.isNiri && page.title === "Window manager"
        icon: "tune"
        SelectRow {
            label: "Animation style"
            subtext: "Workspace travel, scrolling, window opening and tile resizing"
            model: [{value: "atlas", display: "Atlas"}, {value: "smooth", display: "Smooth"}, {value: "elastic", display: "Elastic"}]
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
