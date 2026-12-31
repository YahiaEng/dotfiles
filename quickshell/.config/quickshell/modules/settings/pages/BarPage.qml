// modules/settings/pages/BarPage.qml — page index 2 of the ten-page layout
// (quick-260821-6z1 Task 2 split, D-05/PD-02). Carries the Bar orientation
// SelectRow moved out of AppearancePage.qml, byte-identical in behaviour
// to before the split. Task 8 adds Visibility, Idle auto-hide and the six
// capsule toggles.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../common"
import "../../"
import "../../dashboard"
import "../../bar"
import "../../bar/questTerrain.js" as QuestTerrain
import "../../appearance"

PageBase {
    id: root

    title: "Bar"

    // ── Bar orientation — inline SelectRow over bar-orientation.sh's own
    //    closed two-value set. Current value from the entry model's own
    //    state file; the script owns the write. ─────────────────────────
    SettingsSection {
        id: barSection
        title: "Layout"
        icon: "dock_to_bottom"

        property string pendingOrientation: ""

        Process {
            id: barOrientationProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/bar-orientation.sh", barSection.pendingOrientation]
        }

        // Show the occupied edges and app shelf at the same aspect ratio for each layout.
        Rectangle {
            width: parent.width
            height: 60
            radius: 8
            color: Colours.surfaceContainerHigh
            readonly property string layoutStyle: Prefs.getValue("bar.layout")
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 5 }
                height: 5; radius: 2; color: Colours.primary; visible: parent.layoutStyle === "rails" && !BarEntryModel.isVertical
            }
            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; margins: 5 }
                x: BarEntryModel.orientation === "vertical-left" ? 5 : parent.width - width - 5
                width: 4; color: Colours.primary; visible: parent.layoutStyle === "rails" && BarEntryModel.isVertical
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                height: 13; radius: parent.layoutStyle === "dock" ? 6 : 2
                width: parent.layoutStyle === "dock" ? parent.width * 0.34 : parent.width - 10
                visible: parent.layoutStyle !== "rails"; color: Colours.primaryContainer
                Row {
                    anchors.centerIn: parent; spacing: 5
                    Repeater { model: 4; Rectangle { width: 5; height: 5; radius: 1; color: Colours.onPrimaryContainer } }
                }
            }
        }
        NavRow {
            label: "Desktop theme"
            subtext: ({"pixel-quest": "Stepped HUD and bottom tile rail", windows: "Windows taskbar", macos: "Menu bar and Dock"})[AppearanceStyle.desktop] || "Atlas rails"
            onActivated: AppearanceBackend.openAtelier("desktop")
        }
        ToggleRow {
            visible: Prefs.getValue("bar.layout") !== "rails"
            label: "Auto-hide bottom bar"
            subtext: "Reveal from the bottom edge"
            helpText: "Windows can use the space while the bar is hidden. Move the pointer to the bottom edge to reveal it."
            checked: Prefs.getValue("bar.autohideDock")
            onToggled: value => Prefs.setValue("bar.autohideDock", value)
        }
        SelectRow {
            visible: AppearanceStyle.desktop === "atlas"
            label: "Bar orientation"
            subtext: "Default for displays without an override"
            model: BarEntryModel.orientations
            currentValue: BarEntryModel.orientation
            enabled: !barOrientationProc.running
            onSelected: value => {
                barSection.pendingOrientation = value;
                barOrientationProc.running = true;
            }
        }
        Repeater {
            model: AppearanceStyle.desktop === "atlas" ? Quickshell.screens.filter(output => output.name && output.name !== "FALLBACK") : []
            delegate: SelectRow {
                required property var modelData
                label: modelData.name
                subtext: "Bar orientation on this display"
                model: [{ value: "inherit", display: "Use default" }].concat(BarEntryModel.orientations)
                currentValue: BarEntryModel.overrides?.[modelData.name] || "inherit"
                onSelected: value => BarEntryModel.setOrientation(modelData, value)
            }
        }
        SelectRow {
            visible: BarStyle.shape === "spine"
            label: "Spine frame"
            subtext: "Adaptive uses the slim frame below 900 logical pixels"
            model: [
                { value: "auto", display: "Adaptive" },
                { value: "exact", display: "Caelestia" },
                { value: "slim", display: "Slim" }
            ]
            currentValue: Prefs.getValue("bar.spineFrame")
            onSelected: value => Prefs.setValue("bar.spineFrame", value)
        }
        SelectRow {
            visible: AppearanceStyle.desktop === "atlas"
            label: "Bar shape"
            subtext: "Bar outline and workspace markers"
            helpText: "The shape also changes how related menus connect to the bar."
            model: BarStyle.options
            currentValue: BarStyle.shape
            onSelected: (value) => Prefs.setValue("bar.shape", value)
        }
    }

    SettingsSection {
        visible: AppearanceStyle.pixel
        title: "Pixel Quest bottom bar"
        icon: "terrain"

        ToggleRow {
            label: "RPG bottom bar"
            subtext: "Pixel-art landscape on the bottom rail"
            checked: Prefs.getValue("bar.rpgBottomBar")
            onToggled: value => Prefs.setValue("bar.rpgBottomBar", value)
        }
        SelectRow {
            label: "RPG rail design"
            helpText: "Changes the Pixel Quest landscape. The launcher and dashboard stay on the center hill."
            subtext: "Landscape for the RPG rail"
            enabled: Prefs.getValue("bar.rpgBottomBar")
            model: QuestTerrain.designs
            preferredChoiceWidth: 244
            currentValue: Prefs.getValue("bar.questRailDesign")
            onSelected: value => Prefs.setValue("bar.questRailDesign", value)
        }
        ToggleRow {
            label: "Animate bottom bar"
            subtext: enabled ? "Animate hostile mobs" : "Enable the RPG bottom bar first"
            helpText: "Hostile mobs patrol the landscape. Click one to strike."
            enabled: Prefs.getValue("bar.rpgBottomBar")
            checked: enabled && Prefs.getValue("bar.animateBottomBar")
            onToggled: value => Prefs.setValue("bar.animateBottomBar", value)
        }
    }

    // ── Visibility (Task 8, D-01 bundle 2) — `bar-visibility.sh status`
    //    is THREE-valued (visible/hidden-idle/hidden-hard), so a
    //    ToggleRow's checked/unchecked pair cannot represent it honestly
    //    on its own — the toggle drives the `keybind toggle` verb, and
    //    the real three-valued status rides along as subtext so the
    //    operator sees not just THAT it is hidden but WHY. `main()`
    //    takes an flock before doing anything, so status is polled only
    //    while this page is mounted (a Timer started in
    //    Component.onCompleted, stopped in Component.onDestruction),
    //    never on a background timer that outlives the page. ────────────
    SettingsSection {
        id: visibilitySection
        title: "Visibility"
        icon: "visibility"

        property string statusValue: "visible"

        function refreshStatus() {
            statusProc.running = true;
        }

        Process {
            id: statusProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/bar-visibility.sh", "status"]
            stdout: StdioCollector { id: statusCollector }
            onExited: (code, status) => {
                if (code === 0) {
                    var v = statusCollector.text.trim();
                    if (v.length > 0)
                        visibilitySection.statusValue = v;
                }
            }
        }

        Process {
            id: toggleProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/bar-visibility.sh", "keybind", "toggle"]
            onExited: (code, status) => visibilitySection.refreshStatus()
        }

        Timer {
            id: statusPoll
            interval: 3000
            repeat: true
            onTriggered: visibilitySection.refreshStatus()
        }
        Component.onCompleted: {
            visibilitySection.refreshStatus();
            statusPoll.start();
        }
        Component.onDestruction: statusPoll.stop()

        ToggleRow {
            label: "Bar visible"
            subtext: "Current state: " + visibilitySection.statusValue
            checked: visibilitySection.statusValue === "visible"
            onToggled: (value) => toggleProc.running = true
        }
    }

    // ── Idle auto-hide (Task 8, D-01 bundle 2/D-02) — measured limit,
    //    stated plainly rather than shipping a fake toggle: idle-hide is
    //    wired unconditionally through a hypridle listener
    //    (idle-overrides.sh's own `on-timeout`/`on-resume` block calling
    //    `bar-visibility.sh idle hide`/`idle show`), and idle-overrides.sh
    //    has no per-listener enable/disable knob — only the TIMEOUT
    //    duration, which stays on the Session page's own "Bar idle-hide"
    //    row. Extending idle-overrides.sh for a real on/off gate is out
    //    of this task's file scope. This toggle is real but LIMITED: OFF
    //    immediately shows the bar and remembers the preference; it does
    //    not suppress a FUTURE idle timeout, which is why the subtext
    //    says so rather than implying full control. ─────────────────────
    SettingsSection {
        visible: !Compositor.isNiri
        title: "Idle behaviour"
        icon: "lock_clock"

        Process {
            id: idleShowProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/bar-visibility.sh", "idle", "show"]
        }
        Process {
            id: idleReassertProc
            running: false
            command: [Quickshell.env("HOME") + "/.config/hypr/scripts/bar-visibility.sh", "reassert"]
        }

        ToggleRow {
            label: "Idle auto-hide"
            subtext: "Hide the bar when idle"
            helpText: "The idle timer can still hide the bar again. Change the timeout under Session & power."
            checked: Prefs.getValue("bar.autoHideOnIdle")
            onToggled: (value) => {
                Prefs.setValue("bar.autoHideOnIdle", value);
                if (!value)
                    idleShowProc.running = true;
                else
                    idleReassertProc.running = true;
            }
        }
    }

    // ── Edge bar (quick task 260823-9ak Task 4 R1/R2/R3, replaced with a
    //    five-entry style picker by quick task 260824-ns3 Task 1, Q1/Q2) —
    //    off unmounts both strips entirely (shell.qml's LazyLoader, not a
    //    visible:false binding, since a mounted-but-hidden layer surface
    //    would still hold its exclusiveZone and silently fail R3's "off is
    //    exactly today's behaviour") and the launcher reverts to its
    //    original top-drop direction. No switch anywhere and no
    //    greyed-out row — Q2 forbids a reachable "enabled:false +
    //    style:halo" dead state, and this picker's five values are the
    //    whole state space.
    SettingsSection {
        visible: AppearanceStyle.desktop === "atlas" && !BarStyle.adaptive
        title: "Edge bar"
        icon: "border_horizontal"

        SelectRow {
            id: edgeBarStyleRow
            label: "Edge bar style"
            helpText: "Continuous joins the rails to the bar. Brackets save space and leave panels free-floating. Segmented highlights the active workspace. Halo adds a 2-pixel outline. Off lets the launcher open from the top."
            // One sentence per shape, describing what you will actually
            // SEE — not what the code does. `SelectRow` carries a single
            // subtext, so it follows the selection rather than listing all
            // five at once, which keeps the row one line tall.
            subtext: {
                switch (Prefs.getValue("edgeBar.style")) {
                case "continuous":
                    return "Join the rails to the bar.";
                case "brackets":
                    return "Four corner brackets.";
                case "segmented":
                    return "One top segment per workspace.";
                case "halo":
                    return "Thin outline on all four edges.";
                case "off":
                    return "No edge frame.";
                default:
                    return "Frame around the display.";
                }
            }
            model: [
                { value: "continuous", display: "Continuous" },
                { value: "brackets", display: "Brackets" },
                { value: "segmented", display: "Segmented" },
                { value: "halo", display: "Halo" },
                { value: "off", display: "Off" }
            ]
            currentValue: Prefs.getValue("edgeBar.style")
            onSelected: (value) => Prefs.setValue("edgeBar.style", value)
        }

        // Operator round 11. Reverses D-3 (the bulge was locked as a
        // permanent landmark); offered as a toggle rather than a swap so
        // both shapes stay reachable without a rollback.
        ToggleRow {
            label: "Animate the bulge"
            // True on every style this row is visible for, which is why it
            // says "a permanent one" rather than naming a size: on
            // Continuous switching this off leaves the shallow 4px static
            // bulge, and on Halo it leaves a deeper 6px motionless mass at
            // each centre. Both are landmarks; neither is "nothing".
            // (Segmented used to be in this list — round 12 removed the
            // choice there, see the visibility comment below.)
            subtext: "Raise the center on hover"
            helpText: "The center stays raised while its panel is open. Turn this off to keep the center raised."
            // ── SHOWN ON EXACTLY TWO STYLES ─────────────────────────────
            // An ALLOW-list, not a chain of exclusions. Three of the five
            // styles hide this row for three different reasons, and reading
            // "not brackets and not segmented and not off" tells you none
            // of them; "continuous or halo" is the actual rule.
            //
            //   Brackets  — draws no bulge at all, so there is nothing here
            //               to animate.
            //   Segmented — round 12. The row DID work, but the operator
            //               judged the permanent-merge state and removed
            //               the choice: the merge is the bulge ABSORBING
            //               whole segments, and holding that union reads as
            //               segments simply missing. shell.qml forces the
            //               animated value so the pref cannot strand it.
            //   off       — round 12c, and this REVERSES the reasoning that
            //               used to sit here. That reasoning argued only
            //               against `enabled: false` (ToggleRow has no
            //               styled disabled state, so a disabled row reads
            //               as broken) and then wrongly concluded the row
            //               should stay VISIBLE. Hiding it was the third
            //               option and the right one. The operator: "it has
            //               an 'animate bulge' option inside the settings
            //               menu which obviously does nothing and should
            //               not be there." With no rail mounted there is no
            //               bulge to animate, exactly as on Brackets.
            //
            // The row DECLARATION stays in the file in every case, so
            // settings-index-check's static scan keeps counting it against
            // its RowIndex entry regardless of what is on screen.
            visible: Prefs.getValue("edgeBar.style") === "continuous"
                || Prefs.getValue("edgeBar.style") === "halo"
            checked: Prefs.getValue("edgeBar.animatedBulge")
            onToggled: (value) => Prefs.setValue("edgeBar.animatedBulge", value)
        }
    }

    // ── Capsules (Task 8, D-01 bundle 2/D-02/PD-04) — FIVE capsule-level
    //    ToggleRows, each backed by Prefs.bar.capsules.<id> with a default
    //    of true. FOUR, not six: the "Clock & actions" and "System" parents
    //    were both RETIRED on operator request (2026-08-21) as redundant
    //    once every one of their children gained a per-entry toggle below —
    //    clock/gaming/notifications/settings/power for the first,
    //    cpu/ram/disk/gpu/updates for the second. Both keys are gone from
    //    Prefs' allowlist too, so nothing can write them any more;
    //    capsulesForZone()'s `typeof visible !== "boolean" -> true` guard
    //    means an absent key reads as visible, which is the intended
    //    behaviour. A capsule whose every child is toggled off collapses on
    //    its own — that is the per-entry filter's job, not a parent's. Consumed at
    //    exactly ONE place, BarEntryModel.capsulesForZone() — see that
    //    function's own header for why requiresBackend()/the three
    //    aggregate properties are deliberately NOT filtered. ─────────────
    SettingsSection {
        visible: !BarStyle.bottomBar
        title: "Bar shortcuts"
        icon: "view_module"

        ToggleRow {
            label: "Launcher"
            subtext: "The app-launcher icon"
            checked: Prefs.getValue("bar.capsules.launcher")
            onToggled: (value) => Prefs.setValue("bar.capsules.launcher", value)
        }

        ToggleRow {
            label: "Workspaces"
            subtext: "The workspace indicator"
            checked: Prefs.getValue("bar.capsules.workspaces")
            onToggled: (value) => Prefs.setValue("bar.capsules.workspaces", value)
        }

        ToggleRow {
            label: "Idle inhibitor"
            helpText: "Adds a control to temporarily prevent idle actions such as dimming, locking and suspending."
            subtext: "Prevent idle actions"
            checked: Prefs.getValue("bar.capsules.idleInhibitor")
            onToggled: (value) => Prefs.setValue("bar.capsules.idleInhibitor", value)
        }
    }

    SettingsSection {
        visible: !BarStyle.bottomBar
        title: "Resource indicators"
        icon: "monitoring"

        ToggleRow {
            label: "CPU"
            subtext: "The CPU usage readout"
            checked: Prefs.getValue("bar.entries.cpu")
            onToggled: (value) => Prefs.setValue("bar.entries.cpu", value)
        }

        ToggleRow {
            label: "RAM"
            subtext: "The memory usage readout"
            checked: Prefs.getValue("bar.entries.ram")
            onToggled: (value) => Prefs.setValue("bar.entries.ram", value)
        }

        ToggleRow {
            label: "Disk"
            subtext: "The disk usage readout"
            checked: Prefs.getValue("bar.entries.disk")
            onToggled: (value) => Prefs.setValue("bar.entries.disk", value)
        }

        ToggleRow {
            label: "GPU"
            subtext: "GPU usage on supported hardware"
            checked: Prefs.getValue("bar.entries.gpu")
            onToggled: (value) => Prefs.setValue("bar.entries.gpu", value)
        }

        ToggleRow {
            label: "Updates"
            subtext: "Badge for pending updates"
            checked: Prefs.getValue("bar.entries.updates")
            onToggled: (value) => Prefs.setValue("bar.entries.updates", value)
        }
    }

    SettingsSection {
        visible: !BarStyle.bottomBar
        title: "Media & connectivity"
        icon: "volume_up"

        ToggleRow {
            label: "Media"
            subtext: "Active playback and player controls"
            checked: Prefs.getValue("bar.entries.media")
            onToggled: (value) => Prefs.setValue("bar.entries.media", value)
        }

        ToggleRow {
            label: "Audio"
            subtext: "Volume and mixer controls"
            helpText: "Scroll over the volume icon to adjust the volume."
            checked: Prefs.getValue("bar.entries.audio")
            onToggled: (value) => Prefs.setValue("bar.entries.audio", value)
        }

        ToggleRow {
            label: "Brightness"
            subtext: "Brightness on displays with a backlight"
            checked: Prefs.getValue("bar.entries.brightness")
            onToggled: (value) => Prefs.setValue("bar.entries.brightness", value)
        }

        ToggleRow {
            label: "Network"
            subtext: "Wi-Fi menu and Ethernet status"
            checked: Prefs.getValue("bar.entries.network")
            onToggled: (value) => Prefs.setValue("bar.entries.network", value)
        }

        ToggleRow {
            label: "Bluetooth"
            // Said plainly rather than left to be discovered: the bar reveals
            // bluetooth by hovering the network glyph, so turning Network off
            // while leaving this on leaves bluetooth with nothing to hide
            // behind.
            subtext: "Bluetooth menu and device status"
            helpText: "Hover Network to reveal Bluetooth. Bluetooth gets its own icon when Network is off."
            checked: Prefs.getValue("bar.entries.bluetooth")
            onToggled: (value) => Prefs.setValue("bar.entries.bluetooth", value)
        }

        ToggleRow {
            label: "Battery"
            subtext: "Battery status on supported hardware"
            checked: Prefs.getValue("bar.entries.battery")
            onToggled: (value) => Prefs.setValue("bar.entries.battery", value)
        }
    }

    SettingsSection {
        visible: !BarStyle.bottomBar
        title: "Tray & status"
        icon: "schedule"

        ToggleRow {
            label: "System tray"
            subtext: "Tray icons from apps that minimise to tray"
            checked: Prefs.getValue("bar.capsules.systemTray")
            onToggled: (value) => Prefs.setValue("bar.capsules.systemTray", value)
        }

        SelectRow {
            label: "Tray icon tint"
            subtext: "App tray icon colors"
            model: [
                { value: "tinted", display: "Tinted" },
                { value: "desaturate", display: "Desaturated" },
                { value: "off", display: "Off" }
            ]
            // Migration (round 5) — "monochrome" (the prior build's value,
            // which some installs, including this host during development,
            // already persisted) is not in the model above any more and
            // would otherwise render as raw, unmatched text instead of a
            // selected pill (SelectRow.currentDisplay falls back to the raw
            // currentValue string when no model entry matches it). Mapped
            // forward to "tinted" here, same rule TrayCapsule.qml/
            // TrayPopout.qml apply at their own read sites.
            currentValue: {
                var raw = Prefs.getValue("bar.tray.iconTint");
                return raw === "monochrome" ? "tinted" : raw;
            }
            onSelected: (value) => Prefs.setValue("bar.tray.iconTint", value)
        }

        ToggleRow {
            label: "Clock"
            subtext: "The clock and its popout"
            checked: Prefs.getValue("bar.entries.clock")
            onToggled: (value) => Prefs.setValue("bar.entries.clock", value)
        }

        ToggleRow {
            visible: !Compositor.isNiri
            label: "Gaming mode"
            subtext: "The gaming-mode toggle glyph"
            checked: Prefs.getValue("bar.entries.gaming")
            onToggled: (value) => Prefs.setValue("bar.entries.gaming", value)
        }

        ToggleRow {
            label: "Notifications"
            subtext: "The notification bell and its centre"
            checked: Prefs.getValue("bar.entries.notifications")
            onToggled: (value) => Prefs.setValue("bar.entries.notifications", value)
        }

        ToggleRow {
            label: "Security"
            subtext: "Security status beside notifications"
            checked: Prefs.getValue("bar.entries.security")
            onToggled: (value) => Prefs.setValue("bar.entries.security", value)
        }

        ToggleRow {
            label: "Settings"
            subtext: "Quick Settings button"
            checked: Prefs.getValue("bar.entries.settings")
            onToggled: (value) => Prefs.setValue("bar.entries.settings", value)
        }

        ToggleRow {
            label: "Power"
            subtext: "Power menu button"
            helpText: "Super+Shift+Q opens the power menu even when the button is hidden."
            checked: Prefs.getValue("bar.entries.power")
            onToggled: (value) => Prefs.setValue("bar.entries.power", value)
        }
    }}
