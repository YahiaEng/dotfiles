# Desktop commands and diagnostics

## Purpose

Own shared launch, session, utility, and diagnosis commands.

## Ownership

- `atlas-terminal` chooses Foot or Kitty from the saved terminal preference. `app-launch` owns UWSM app launch and scope handling.
- The session helpers coordinate shared compositor behavior. The test directory owns the regression fixtures and drivers.

## Local Contracts

- Preserve literal argv, title, working directory, app ID, and hold semantics for terminal callers. Retain standalone operation for recovery paths that run while Quickshell is unavailable.
- Keep explicit menu and Settings routes on the shell IPC path where the command already uses it.

## Work Guidance

- When checking a command exposed by a shortcut or menu, test the public entry point and the relevant compositor.

## Verification

- Use `keybind-doctor`, `quickshell-doctor`, `settings-index-check`, and `motion-lint` as appropriate.

## Child DOX Index

- [Desktop regression suites](tests/AGENTS.md) covers `tests/`.
