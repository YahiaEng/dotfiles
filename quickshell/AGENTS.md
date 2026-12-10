# Quickshell package

## Purpose

Own the Atlas Shell surfaces and shared session-facing UI.

## Ownership

- `.config/quickshell/shell.qml` assembles the shell, exposes IPC surfaces, and selects the output for panels. `.config/systemd/user/` owns user service definitions.
- Unindexed module directories inherit this contract. The child docs cover shared behavior and the more specialized surfaces.

## Local Contracts

- `quickshell.service` is the normal runtime. Check the current reload in `~/.cache/quickshell.log` for `Configuration Loaded` before reviewing behavior.

## Work Guidance

- Open live UI through the normal hotkey, button, or menu. Capture and inspect the running result. Record animation when timing or travel matters and compare directly with supplied references.
- Use `systemctl --user restart quickshell.service` when a service restart is needed. Record the compositor, scale, and output used for a live check.

## Verification

- Use `hypr/.config/hypr/scripts/quickshell-doctor --self-test` for the shell invariants.

## Child DOX Index

- [Shared Quickshell modules](.config/quickshell/modules/AGENTS.md) covers `.config/quickshell/modules/`.
