# Launcher and menus

## Purpose

Own Atlas app search, the main menu, and its picker modes.

## Ownership

- `MenuTree.qml` declares menu items. `Launcher.qml` mounts modes and handles keyboard navigation. `LauncherState.qml` owns shared query and route state.

## Local Contracts

- Keep the in-process QML launcher and shared picker routing. The active compositor’s shortcut catalogue drives **Learn → Keybinds**.
- Commands that outlive the launcher use the shared detached launch path. Theme and wallpaper selections use the shared theme application paths.
- The AI menu exposes the AI workspace and ComfyUI. Preserve search access to opening and stopping ComfyUI, the Pony preset, Civitai imports, and opening the models folder across all launcher layouts.

## Work Guidance

- Verify opened mode, focus, dismissal, and geometry from the normal entry point rather than relying solely on an IPC response.

## Verification

- Run `hypr/.config/hypr/scripts/tests/atlas-shortcuts.py --captures <directory>` when changing configured entry points.

## Child DOX Index
