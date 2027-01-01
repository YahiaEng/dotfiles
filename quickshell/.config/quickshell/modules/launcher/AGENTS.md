# Launcher and menus

## Purpose

Own Atlas app search, the main menu, and its picker modes.

## Ownership

- `MenuTree.qml` declares menu items. `Launcher.qml` mounts modes and handles keyboard navigation. `LauncherState.qml` owns shared query and route state.
- `MenuMark.qml` uses the active theme’s symbol renderer for branded AI entries in the menu and command search.
- `ThemeMode.qml` owns the Press switcher. `PressCard.qml` draws the fan with original prints from `assets/press/`. `PressPreview.qml` shows the selected sample and the Before comparison.
- `WallpaperMode.qml` owns the floating Film picker. `FilmDeck.qml` advances the strip, `FilmSearch.qml` holds draft filters, `FilmThemeFilter.qml` provides the shared folder selector and `WallpaperTile.qml` loads posters and stills.

## Local Contracts

- Label the **Super+T** choices **Themes** for whole-shell styles and **Colors** for the active theme's palette. Load the color catalog while browsing themes. Start each tab on its saved choice and retain separate selections until dismissal.
- Keep Press floating on the invoking display. Leave the desktop visible around and between the cards, search, controls and preview. Use the committed shell colors for controls. A click outside dismisses the menu.
- Keep the bar, launcher and dashboard samples in `assets/desktops/` in sync with all six themes. Capture isolated sessions with sample workspaces. Label these as theme samples. For Colors, render the active dashboard layout on the current wallpaper.
- Clicking the selected card or pressing Space opens its preview. Hold Before or B to compare. Search selects a card. Only Apply or Enter outside search may submit the selection to the theme engine.
- **Super+B** uses the same labels and values as Settings from `BarEntryModel.orientations`. Preselect the saved default and preserve per-display overrides.
- The macOS application search uses centered Spotlight geometry and the Dock artwork. Preserve keyboard navigation and the shared query and result model.
- On adaptive bars outside Spine, give the Super tap main menu and Super+Space app search the same bar anchor. Keep Press and Film outside this placement path.
- Keep the in-process QML launcher and shared picker routing. The active compositor’s shortcut catalogue drives **Learn → Keybinds**.
- Commands that outlive the launcher use the shared detached launch path. Theme and wallpaper selections use the shared theme application paths.
- Use cached posters for Film, grid and search. Load the original still for settled inspection, larger display sizes or poster failure. Defer color sampling until the selection settles.
- In **Super+W**, each theme is a top-level folder in `~/Pictures/Wallpapers`. Use the exact folder key for filtering and the same display name for the film stamp, grid and search. Keep **All themes** beside Favorites. Rebind recycled frames when the poster key changes.
- Mount search on demand. Pick the software-rendered Film namespace before mapping a direct Super+W window and keep it stable until dismissal.
- Keep **Super+W** on the invoking output. Advance the picture, sprockets, collection and frame number together inside a fixed opening. Reverse from the current position, wrap by one frame and skip travel when motion is disabled.
- Accumulate partial wheel steps over the full deck, including the center. Preserve the single-step film advance and shorten travel from the current position on repeated input.
- Keep Space for preview and G for grid visible. Hold B to compare with the current wallpaper. In search, Enter selects a result. Only Apply or Enter outside search may call `WallpaperLibrary.apply`.
- In the Super tap menu, keep **Apps → All Apps** and **Custom app** first, followed by YouTube and saved websites in alphabetical order. Refresh on launcher open. Pass only the action or app ID as a literal argument to `atlas-web-app` from both menu and command search.
- The AI menu exposes the AI workspace and ComfyUI. Keep opening and stopping ComfyUI, Civitai imports, and the models folder searchable across launcher layouts. Use the active theme's artwork for branded AI tools and AI actions. Keep the workspace sparkle for the AI destination.

## Work Guidance

- Verify opened mode, focus, dismissal, and geometry from the normal entry point rather than relying solely on an IPC response.

## Verification

- Open **Super+T** on the focused output. Check card movement, Tab, search, preview, comparison and Escape. Confirm browsing leaves the other outputs and saved appearance unchanged.
- Check **Super+W** with empty and warm caches, wheel input over the center, arrows, rapid reversals, side clicks, Space, B, G, favorites, search and Escape. Test actual submission with an isolated wallpaper picker.
- Run `hypr/.config/hypr/scripts/tests/atlas-shortcuts.py --captures <directory>` when changing configured entry points.

## Child DOX Index

- [AI menu artwork](icons/AGENTS.md) covers `icons/`.
