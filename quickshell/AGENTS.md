# Quickshell package

## Purpose

Own the Atlas Shell surfaces and shared session-facing UI.

## Ownership

- `.config/quickshell/shell.qml` assembles the shell, exposes IPC surfaces, and selects the output for panels. `.config/systemd/user/` owns user service definitions.
- `.config/quickshell/scripts/codex-notify` connects Codex completion events to the desktop notification service independently of the terminal.
- Unindexed module directories inherit this contract. The child docs cover shared behavior and the more specialized surfaces.

## Local Contracts

- `.config/quickshell/assets/logo.svg` is the Skybearer master with centered Prism Wing light on a dark disc. In that directory run `resvg logo.svg logo.png` to refresh the 512 px avatar shared by the default `~/.face` link and bundled Atlas greeter.

- `qs ipc call bar surfacePlan` reports per-output geometry, panel names and edges for the watchdog. Its `reservations` array gives expected logical pixels in left, top, right, bottom order, including anchored margins. Return null for that field while a planned surface is unavailable.

- Route menu and panel requests to the invoking output, including on Weaselway. Use keyboard focus for shortcuts and retain the chosen output while the surface is open.
- Use original vector artwork in `.config/quickshell/assets/macos/` for the macOS desktop. Keep its theme picker previews in sync with the live Dock, Spotlight and Control Center. The macOS system cues use original synthesis.
- In the macOS desktop, route shortcuts and page links back to the existing minimized window. Leave the Dock and menu bar reachable while Atlas windows are open.
- `quickshell.service` is the normal runtime. Check the current reload in `~/.cache/quickshell.log` for `Configuration Loaded` before reviewing behavior.
- The desktop notification name activates the same Quickshell unit when a Wayland session is available.
- Mark Codex completions with the boolean `x-atlas-codex-completion` hint and keep prompts and replies out of alerts. Preserve an existing explicit Codex `notify` command.
- Give every action in a sound pack a distinct rhythm, pitch contour, or texture that fits the theme. Keep the Pixel Quest notification brief and subdued. Stowed system themes point to the shell's recordings.

## Work Guidance

- Before implementing a desktop redesign, research distinct options, prototype them outside the live configuration, test and refine them, then show the user a preview for approval.
- Open live UI through the normal hotkey, button, or menu. Capture and inspect the running result. Record animation when timing or travel matters and compare directly with supplied references.
- Use `systemctl --user restart quickshell.service` when a service restart is needed. Record the compositor, scale, and output used for a live check.

## Verification

- Use `hypr/.config/hypr/scripts/quickshell-doctor --self-test` for the shell invariants.
- Run `python verify/sound-packs-test.py` for sound pack coverage, cue similarity, and system theme links.

## Child DOX Index

- [Shared Quickshell modules](.config/quickshell/modules/AGENTS.md) covers `.config/quickshell/modules/`.
