# Privileged desktop installation

## Purpose

Own operating-system artifacts and privileged setup and recovery tools.

## Ownership

- `install-checkpoints` and `usr/local/bin/arch-checkpoint` own recovery. `usr/share/` holds session and greeter artifacts. `atlas-cursor/` owns pinned compositor renderer builds.

## Local Contracts

- Publish through the corresponding installer. The normal Stow package list excludes this system tree.

## Work Guidance

- Use disposable Arch environments for boot, restore, and greeter verification when testing affects system state.

## Verification

- Use the installer plan and the verification scenarios in `VERIFICATION.md`.

## Child DOX Index

- [Pinned cursor renderers](atlas-cursor/AGENTS.md) covers `atlas-cursor/`.
