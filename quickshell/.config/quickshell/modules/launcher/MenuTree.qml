// MenuTree.qml — the 9 D-2 verb-based menu roots (quick task 260822-sht,
// Task 3), replacing the retired backend's 6-TOML / 36-entry `menus`
// provider with a QML data model. **All 36 existing entries are re-homed;
// none is dropped** — every non-clipboard `actions.open` string below was
// copied BYTE-IDENTICAL from the retired backend's own menus TOML files
// (parsed programmatically, not hand-transcribed, specifically to rule out
// a transcription slip in a Nerd Font private-use-area glyph or an escaped
// quote) — see this task's own `<verify>` gate, which re-parses those same
// six TOMLs with `tomllib` and names any leaf command missing from this
// file byte-for-byte.
//
// ── Why `command` values are BACKTICK template literals, not double-quoted
//    strings ─────────────────────────────────────────────────────────────
// Several retired commands carry embedded double quotes (`Claude Code`'s
// `--title "Claude Code"`, `Power`'s `hl.dsp.global("quickshell:power-menu")`)
// or embedded single quotes (`Power`'s own `hyprctl dispatch '...'` wrapper).
// A double-quoted QML string literal would need `\"` to hold the former; a
// single-quoted one would need `\'` for the latter — either escaping
// mutates the file's raw byte sequence away from the TOML's own resolved
// string, which is exactly what this task's `<verify>` gate string-matches
// against (`a not in src`, a plain substring test on the file's raw text,
// not a re-parsed/re-escaped comparison). A backtick template literal has
// no other reason to need `\"` or `\'` here (none of these 30 commands
// contain a literal backtick or a `${` sequence — verified by scanning all
// 30 before writing this file), so it is the one QML string form that
// reproduces every retired command's exact bytes unmodified.
//
// ── Node schema ───────────────────────────────────────────────────────────
// Nodes carry a themed icon role and can provide a bundled brand mark.
// A node is either a SUBMENU (`children: [...]`, no `command`) or a LEAF
// (`command`, no `children`). A leaf's `command` is `null` when the entry
// carries a `mode` instead: `MenuMode.qml`'s `activate()` switches
// `LauncherState.mode` to that string and does NOT dismiss the launcher,
// the same mechanism a typed route prefix uses (Task 2's router). Three
// leaves use this today — Apps' own child (`mode: "apps"`, R-3, Task 4),
// System's System info (`mode: "systeminfo"`, R-2,
// Task 4) — plus Tools ▸ Clipboard, whose retired TOML action IS still
// recorded here verbatim for reversibility even though `mode: "clipboard"`
// means it is NEVER executed — the ONE entry Task 3's own plan text named
// as the deliberate exception to "byte-identical AND executed". Task 8
// (quick task 260822-sht) has now wired `mode: "clipboard"` to a real
// component (ClipboardMode.qml). No leaf carries `placeholder: true`
// any more — Tools ▸ Emoji (`mode: "symbols"`, Task 7, EmojiMode.qml)
// and Learn ▸ Keybinds (`mode: "keybinds"`, Task 9, KeybindsMode.qml)
// were the last two, both now wired to real components.
// Style ▸ Theme and Style ▸ Bar orientation route to their own launcher modes.
pragma Singleton
import QtQuick
import Quickshell
// Prefs (quick task 260825-wj2 Task 2) — resolves the modules/-root
// `qs.modules` manifest, the same relative import `Launcher.qml` (this
// directory's own sibling) already uses to reach the same singleton.
import ".."

Singleton {
    id: root

    readonly property bool weaselway: Quickshell.env("DONT_PROMPT_WSL_INSTALL") === "1"
    readonly property string desktopLauncher: Quickshell.env("HOME") + "/dotfiles/wsl/launch-desktop"

    readonly property var roots: [
        {
            text: "  Apps",
            icon: "apps",
            children: [
                {
                    text: "  Application list",
                    icon: "list_alt",
                    command: null,
                    mode: "apps"
                },
            ]
        },
        {
            text: "  Capture",
            icon: "photo_camera",
            children: [
                { text: "Capture panel", icon: "screenshot_region", mode: "capture" }
            ]
        },
        {
            text: "  Tools",
            icon: "handyman",
            children: [
                {
                    // Superseded by EmojiMode.qml (quick task 260822-sht,
                    // Task 7) — `mode` wins over `command` in
                    // MenuMode.qml's activate(); `command` is kept
                    // byte-identical to the retired TOML action for the
                    // record, same precedent as Style ▸ Theme/Bar
                    // orientation above.
                    text: "  Emoji",
                    icon: "sentiment_satisfied",
                    command: `~/.config/hypr/scripts/emoji-picker.sh`,
                    mode: "symbols"
                },
                {
                    text: "  Colour picker",
                    icon: "colorize",
                    command: `~/.config/hypr/scripts/color-picker.sh`
                },
                {
                    // The named exception to this file's byte-identical
                    // rule (see header comment): the retired TOML action
                    // embedded the old dmenu-picker pipeline directly, which
                    // does not apply once `mode` routes to ClipboardMode.qml
                    // instead — `command` is unused whenever `mode` is set
                    // (MenuMode.qml's activate() returns on the `mode`
                    // branch before ever reading `command`).
                    text: "  Clipboard",
                    icon: "content_paste",
                    command: null,
                    mode: "clipboard"
                },
                {
                    // New leaf, no retired TOML precedent (quick task
                    // 260822-sht, Task 6, consumer 4) — routes to
                    // ConfirmMode.qml's destructive-safe confirm, which
                    // invokes `clipboard-wipe.sh --yes` only on an
                    // explicit "Yes" pick.
                    text: "  Clipboard wipe",
                    icon: "delete_sweep",
                    command: null,
                    mode: "clipboardwipe"
                },
            ]
        },
        {
            text: "  Style",
            icon: "brush",
            children: [
                {
                    text: "Desktop themes", icon: "desktop_theme", mode: "theme"
                },
                {
                    text: "Color palettes", icon: "palette", mode: "palette"
                },
                {
                    text: "  Wallpaper",
                    icon: "wallpaper",
                    mode: "wallpaper"
                },
                {
                    text: "Edit desktop widgets",
                    icon: "edit_widgets",
                    command: "qs ipc call desktopWidgets edit"
                },
                {
                    text: "  Icon theme",
                    icon: "icon_theme",
                    // Superseded by the Atelier (quick task
                    // 260828-ah9, D-01) — `appearance` wins over
                    // `command` in MenuMode.qml's activate(), the
                    // same wins-over-stale-command precedent
                    // Theme/Bar orientation set above with `mode`.
                    // `command` names the shim this leaf used to
                    // launch; that file is deleted now, kept here
                    // only as the record of what this leaf used to
                    // do.
                    command: `~/.config/hypr/scripts/icon-theme-switch.sh`,
                    appearance: "icons"
                },
                {
                    text: "  Font",
                    icon: "font_download",
                    // Same precedent as Icon theme above.
                    command: `~/.config/hypr/scripts/font-switch.sh`,
                    appearance: "fonts"
                },
                {
                    text: "  Bar orientation",
                    icon: "view_column",
                    // Superseded by PickerMode (quick task 260822-sht,
                    // Task 5, consumer 6) — same `mode`+stale-`command`
                    // pairing as Theme above. `bar-orientation.sh` no
                    // longer has an interactive path, so this `command`
                    // is unreachable dead reference text now, not a live
                    // fallback.
                    command: `~/.config/hypr/scripts/bar-orientation.sh`,
                    mode: "barorientation"
                },
            ]
        },
        {
            text: "  Setup",
            icon: "tune",
            children: [
                {
                    text: "  Settings",
                    icon: "settings",
                    command: `qs ipc call settings open`
                },
                {
                    text: "  Network",
                    icon: "wifi",
                    command: `qs ipc call settings openPage network`
                },
                {
                    text: "  Bluetooth",
                    icon: "bluetooth",
                    command: `qs ipc call settings openPage bluetooth`
                },
                {
                    text: "  Audio",
                    icon: "volume_up",
                    command: Prefs.getValue("apps.audio") === "pavucontrol" ? `qs ipc call settings openPage audio`
                        : `uwsm app -- ${Prefs.getValue("apps.audio")}`
                },
                {
                    text: "  Display",
                    icon: "desktop_monitor",
                    command: root.weaselway ? `"${root.desktopLauncher}" --display-settings` : `qs ipc call settings openPage display`
                },
            ]
        },
        {
            text: "  Play",
            icon: "sports_esports",
            children: [
                {
                    text: "  Steam",
                    icon: "stadia_controller",
                    command: root.weaselway ? `uwsm app -- steam.desktop` : `uwsm app -- steam`
                },
                {
                    text: "  Lutris",
                    icon: "extension",
                    command: `uwsm app -- gamemoderun mangohud lutris`
                },
                {
                    text: "  Heroic",
                    icon: "shield",
                    command: `uwsm app -- heroic`
                },
                {
                    text: "  ProtonUp-Qt",
                    icon: "science",
                    command: `uwsm app -- protonup-qt`
                },
                {
                    text: "  Gaming mode",
                    icon: "flash_on",
                    command: `~/.config/hypr/scripts/gaming-mode-toggle.sh`,
                    hyprlandOnly: true
                },
            ]
        },
        {
            text: "AI",
            icon: "auto_awesome",
            mark: "ai-menu",
            children: [
                {
                    text: "Claude",
                    icon: "chat",
                    mark: "claude-color",
                    command: `~/.config/hypr/scripts/ai-webapp-launch.sh https://claude.ai`
                },
                {
                    text: "ChatGPT",
                    icon: "smart_toy",
                    mark: "openai",
                    command: `~/.config/hypr/scripts/ai-webapp-launch.sh https://chatgpt.com`
                },
                {
                    text: "Gemini",
                    icon: "flare",
                    mark: "gemini-color",
                    command: `~/.config/hypr/scripts/ai-webapp-launch.sh https://gemini.google.com`
                },
                {
                    text: "Perplexity",
                    icon: "search",
                    mark: "perplexity-color",
                    command: `~/.config/hypr/scripts/ai-webapp-launch.sh https://perplexity.ai`
                },
                {
                    text: "Claude Code",
                    icon: "terminal",
                    mark: "claudecode-color",
                    command: `atlas-terminal --app-id ai-claude-code --title "Claude Code" -- claude`
                },
                {
                    text: "Local models",
                    icon: "memory",
                    mark: "ollama",
                    command: `~/.config/hypr/scripts/ai-local-models.sh`
                },
                {
                    text: "ComfyUI",
                    icon: "image",
                    mark: "comfyui-color",
                    children: [
                        {
                            text: "Open ComfyUI",
                            icon: "open_in_new",
                            mark: "open-comfyui",
                            command: `~/.config/hypr/scripts/atlas-comfyui open`
                        },
                        {
                            text: "Add a Civitai model",
                            icon: "add",
                            mark: "civitai-color",
                            command: `~/.config/hypr/scripts/atlas-comfyui models`
                        },
                        {
                            text: "Open models folder",
                            icon: "folder",
                            mark: "models-folder",
                            command: `~/.config/hypr/scripts/atlas-comfyui folder`
                        },
                        {
                            text: "Stop ComfyUI",
                            icon: "stop",
                            mark: "stop-comfyui",
                            command: `~/.config/hypr/scripts/atlas-comfyui stop`
                        }
                    ]
                },
                {
                    text: "AI Workspace",
                    icon: Compositor.aiWorkspaceGlyph,
                    mark: "ai-workspace",
                    command: `~/.config/hypr/scripts/ai-workspace.sh`
                },
            ]
        },
        {
            text: "  Learn",
            icon: "menu_book",
            children: [
                {
                    text: "  Keybinds",
                    icon: "keyboard",
                    mode: "keybinds"
                },
            ]
        },
        {
            text: "  System",
            icon: "computer",
            children: [
                {
                    text: "  Power",
                    icon: "power_settings_new",
                    command: "qs ipc call power toggle"
                },
                {
                    text: "  Updates",
                    icon: "deployed_code_update",
                    command: null,
                    // Opens the package workbench on its Updates filter
                    // (quick task 260828-75k, operator round 2). Was
                    // `mode: "updates"` -> UpdatesMode.qml, a read-only
                    // list that duplicated the bar popout and could act on
                    // nothing; the workbench shows the same pending set
                    // AND can update all of them, or one of them.
                    workbench: "updates"
                },
                {
                    text: "  System info",
                    icon: "system_info",
                    command: null,
                    mode: "systeminfo"
                },
            ].concat(root.weaselway ? [{
                text: "  Show Windows",
                icon: "show_windows",
                command: `"${root.desktopLauncher}" --hide`
            }] : [])
        },
    ].map(menu => Object.assign({}, menu, { children: menu.children.filter(item =>
        !(item.hyprlandOnly && Compositor.isNiri) && !(item.mode === "barorientation" && AppearanceStyle.desktop !== "atlas")) }))
}
