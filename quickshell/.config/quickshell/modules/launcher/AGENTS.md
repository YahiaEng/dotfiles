# Launcher and menus

## Purpose

Own Atlas app search, the main menu, and its picker modes.

## Ownership

- `MenuTree.qml` declares menu items. `Launcher.qml` mounts modes and handles keyboard navigation. `LauncherState.qml` owns shared query and route state.
- `MenuMark.qml` uses the active theme’s symbol renderer for branded AI entries in the menu and command search.

## Local Contracts

- Label the **Super+T** choices **Themes** for whole-shell styles and **Colors** for the active theme's palette. Keep this vocabulary in design previews and the eventual redesign.
- Prepare the palette catalog while browsing themes and reuse it across mode changes. Center the saved palette before previewing a selection so the shell never flashes the first result.
- **Super+B** uses the same labels and values as Settings from `BarEntryModel.orientations`. Preselect the saved default and preserve per-display overrides.
- The macOS application search uses centered Spotlight geometry and the Dock artwork. Preserve keyboard navigation and the shared query and result model.
- Keep the in-process QML launcher and shared picker routing. The active compositor’s shortcut catalogue drives **Learn → Keybinds**.
- Commands that outlive the launcher use the shared detached launch path. Theme and wallpaper selections use the shared theme application paths.
- Use cached thumbnails for gallery side cards. Load the detailed still only for the settled selection and fall back to the original if thumbnail generation fails.
- In the Super tap menu, keep **Apps → All Apps** and **Custom app** first, followed by YouTube and saved websites in alphabetical order. Refresh on launcher open. Pass only the action or app ID as a literal argument to `atlas-web-app` from both menu and command search.
- The AI menu exposes the AI workspace and ComfyUI. Keep opening and stopping ComfyUI, Civitai imports, and the models folder searchable across launcher layouts. Use the active theme's artwork for branded AI tools and AI actions. Keep the workspace sparkle for the AI destination.

## Work Guidance

- Verify opened mode, focus, dismissal, and geometry from the normal entry point rather than relying solely on an IPC response.

## Verification

- Run `hypr/.config/hypr/scripts/tests/atlas-shortcuts.py --captures <directory>` when changing configured entry points.

## Child DOX Index

- [AI menu artwork](icons/AGENTS.md) covers `icons/`.
