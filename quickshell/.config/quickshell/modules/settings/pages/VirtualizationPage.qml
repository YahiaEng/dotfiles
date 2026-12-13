// modules/settings/pages/VirtualizationPage.qml — quick task 260829-vfi.
//
// The Windows VM's surface: its state, and which host drives it may
// reach.
//
// Owns NO Process children. Every probe and the privileged action live on
// the `VirtualizationBackend` singleton, for the reason UpdatesPage's
// header states and SecurityPage repeats: `Pages.qml:_swapTo` destroys a
// page before incubating the next, so a page-scoped Process dies the
// instant the operator clicks another rail item. A pkexec action here
// raises an authentication dialog and lives for as long as it takes
// someone to type a password — far longer than this page does.
import QtQuick
import QtQuick.Layouts
import ".."
import "../common"
import "../../"
import "../../virtualization"

PageBase {
    id: root

    title: "Virtualization"

    Component.onCompleted: VirtualizationBackend.refreshAll()

    // ── Let the polkit prompt have focus ──────────────────────────────
    // Linking a drive raises an EXTERNAL toplevel (the polkit agent).
    // Settings' HyprlandFocusGrab is exclusive and cannot include another
    // process's window, so without this the operator's click on the
    // password box reads as a click outside the grab: Settings takes
    // focus back and the prompt drops behind it.
    //
    // A Binding rather than an assignment so the hold is RELEASED if this
    // page is destroyed mid-action; a leaked hold would disable
    // click-outside-dismiss for the rest of the session.
    Binding {
        target: root.sState
        property: "externalDialogOpen"
        value: VirtualizationBackend.actionRunning
        restoreMode: Binding.RestoreBindingOrValue
    }

    // Rows for the drives arrive from an async lsblk parse. Without this
    // the focus walker collects the section while `drives` is still empty
    // and keyboard navigation silently skips every drive row forever.
    Connections {
        target: VirtualizationBackend
        function onDrivesProbedChanged() { root.sState.focusRowsInvalidated(); }
    }

    SettingsSection {
        title: "Windows VM"
        icon: "computer"

        InfoRow {
            label: "Status"
            icon: "play_circle"
            subtext: !VirtualizationBackend.vmProbed ? "Checking…"
                   : !VirtualizationBackend.vmDefined
                     ? "Not defined — run: virsh define ~/dotfiles/vfio/win11-gaming.xml"
                     : VirtualizationBackend.vmState
        }

        InfoRow {
            label: "Passthrough"
            icon: "memory"
            subtext: "GPU, USB and analog audio"
            helpText: "The guest gets the RTX 3070 and its HDMI audio, the CPU USB controller for the keyboard, mouse and USB audio, and onboard analog audio."
        }

        InfoRow {
            label: "Single-GPU"
            icon: "warning"
            subtext: "Starting the VM closes this desktop until the VM stops."
            helpText: "The guest takes exclusive control of the only GPU. Save your desktop work before starting the VM."
        }
    }

    SettingsSection {
        title: "Linked drives"
        icon: "hard_drive"

        // This row WRAPS (InfoRow is the only one in Settings that does), so
        // it is where the long-form explanation belongs. The drive rows below
        // are ToggleRows and elide, so their notes stay terse.
        InfoRow {
            label: "Before linking"
            icon: "info"
            subtext: "Disable Windows Fast Startup and shut down fully."
            helpText: "Run powercfg /h off as a Windows administrator. Linking is blocked while NTFS is hibernated because guest writes could corrupt it."
        }

        InfoRow {
            label: "What the Windows drive toggle does"
            icon: "swap_horiz"
            // C: and Main were two rows until 260829-czi. They are one now:
            // the only way to have C: is to hand over the disk it boots
            // from, and Main is a partition of that same disk, so it comes
            // along whether or not a second row says so. Two toggles could
            // express a combination the hardware cannot provide.
            subtext: "Boot the physical Windows disk when enabled."
            helpText: "The guest gets the whole disk, including C:, recovery and Main. Atlas updates the VM configuration. Turning the switch off restores the qcow2 guest disk."
        }

        InfoRow {
            label: "Before switching it on"
            icon: "shield"
            subtext: "Keep Windows hibernation and device encryption off."
            helpText: "Windows 11 can re-enable device encryption. Check it before booting the physical disk in the VM. A recovery key sealed to the virtual TPM can prevent a normal hardware boot."
        }

        Repeater {
            model: VirtualizationBackend.drives

            delegate: ToggleRow {
                required property var modelData

                readonly property string reason:
                    VirtualizationBackend.blockedReason(modelData)
                readonly property bool blocked: reason.length > 0

                // NOTE: no `icon:` here. ToggleRow does not HAVE that property
                // — only InfoRow does — and assigning it made the whole
                // Settings type fail to load. Every static gate passed that
                // (197/0), because a lazily-loaded page is only ever type-
                // checked when something instantiates it; the sole instrument
                // was opening the page over IPC and reading quickshell.log.
                label: modelData.title
                indexLabel: modelData.title
                checked: VirtualizationBackend.isLinked(modelData.key)
                enabled: !blocked && !VirtualizationBackend.actionRunning

                subtext: {
                    const size = VirtualizationBackend.sizeText(modelData.bytes);
                    const dev = modelData.dev.length > 0 ? modelData.dev : "absent";
                    const head = dev + " · " + size
                               + (modelData.fstype.length > 0 ? " · " + modelData.fstype : "");
                    return blocked ? head + " — " + reason
                                   : head + " — " + modelData.note;
                }

                onToggled: value => {
                    if (blocked)
                        return;
                    VirtualizationBackend.runAction(
                        (value ? "link-" : "unlink-") + modelData.key);
                }
            }
        }

        InfoRow {
            visible: VirtualizationBackend.actionError.length > 0
            label: "Last error"
            icon: "error"
            subtext: VirtualizationBackend.actionError
        }
    }
}
