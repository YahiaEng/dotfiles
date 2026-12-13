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
    CursorControls {
        visible: page.title === "Input"
    }

    SettingsSection {
        visible: page.windowManager
        title: "Tiled windows"
        icon: "grid_view"
        enabled: !layoutProcess.running
        SelectRow {
            label: "Window spacing"
            subtext: "Space between windows and bars"
            model: [{value:"compact", display:"Compact · 12 px"}, {value:"atlas", display:"Atlas · 20 px"},
                    {value:"spacious", display:"Spacious · 28 px"}]
            currentValue: page.layout.spacing ?? "atlas"
            onSelected: value => page.configure("spacing", value)
        }
        ToggleRow {
            label: "Window borders"
            subtext: "Two-pixel outline on tiled windows"
            checked: page.layout.borders === "on"
            onToggled: value => page.configure("borders", value ? "on" : "off")
        }
    }
    SettingsSection {
        visible: page.windowManager
        title: "Workspace navigation"
        icon: "view_carousel"
        NavRow {
            label: "Workspace overview"
            subtext: "Super+Tab to see open windows"
            icon: "grid_view"
            onActivated: Quickshell.execDetached(["qs", "ipc", "call", "overview", "toggle"])
        }
        InfoRow { visible: page.layoutError !== ""; label: "Layout settings"; subtext: page.layoutError }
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
            subtext: "Open the configuration in Neovim"
            icon: "edit"
            onActivated: AppLaunch.execDetached([AppLaunch.terminalLauncher, "--", "nvim",
                Quickshell.env("HOME") + (Compositor.isMango ? "/.config/mango/config.conf" : Compositor.isUmbriel ? "/.config/umbriel/config.toml" : "/.config/niri-local.kdl")])
        }
    }
}
