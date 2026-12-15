# Privileged desktop installation

## Purpose

Own operating-system artifacts and privileged setup and recovery tools.

## Ownership

- `install-checkpoints` and `usr/local/bin/arch-checkpoint` own recovery. `usr/share/` holds session and greeter artifacts. `atlas-cursor/` owns pinned compositor renderer builds.
- `install-atlas-greeter` manages the Atlas and Qylock SDDM themes. `qylock-themes.json` pins the upstream revision and selectable Qt 6 themes.
- `install-sddm-sessions` publishes the native SDDM session directories and their drop-in. The compositor installers register their UWSM launchers for this catalog.

## Local Contracts

- Publish through the corresponding installer. The normal Stow package list excludes this system tree.
- On WSL, install the FreshClam drop-in that applies the packaged `/run/clamav` tmpfiles rule before startup. WSL can mask the global tmpfiles setup unit.
- Resolve the effective SDDM selection from system configuration. Install complete local assets before changing the managed selection. Keep external Qylock assets out of Git and preserve the system's other SDDM settings.
- Install the login theme publisher and its polkit action through `install-atlas-greeter --setup-graphical`. Fetch and stage artwork as the desktop user. The installed root-owned publisher accepts the staged files for one authorized selection.
- Signal the authorization phase to Settings immediately before starting polkit, after staging any assets.
- Expose only installed Atlas compositor sessions to SDDM. Use plain compositor names, retain their UWSM entry points, and keep the session catalog independent of theme selection.
- Reuse a valid pre-transaction checkpoint across the pacman transactions of the same live Paru full update. Keep independent and manual checkpoints outside that grouping.
- Exclude WSL-provided mounts, including the running kernel's headers under `/usr/src`, from checkpoint capture and restore. Reject unexpected mounts in managed trees.

## Work Guidance

- Use disposable Arch environments for boot, restore, and greeter verification when testing affects system state.

## Verification

- Use the installer plan and the verification scenarios in `VERIFICATION.md`.
- Run `python verify/sddm-themes-test.py` and review changed greeters with `sddm-greeter-qt6 --test-mode`.
- Run `python verify/checkpoint-updates-test.py` for package checkpoint grouping and recovery cases.

## Child DOX Index

- [Pinned cursor renderers](atlas-cursor/AGENTS.md) covers `atlas-cursor/`.
