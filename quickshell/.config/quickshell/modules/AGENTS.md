# Shared Quickshell modules

## Purpose

Keep cross-surface state, theming, and session behavior shared across the six desktop styles.

## Ownership

- `Colours.qml`, `AppearanceStyle.qml`, and `Motion.qml` own the common palette, style, and motion interface. `Prefs.qml` owns persistent shell preferences.
- `Compositor.qml` exposes per-session state. `AppLaunch.qml` and the shared launch helpers own process handoff.
- `appearance/AtRailGrip.qml` handles sidebar drag geometry for Atelier and Settings.
- `HomeIcon.qml` draws the shared Home Computer artwork from `home-icons.js`, including the AI brands.
- `SelectionListView.qml` keeps the selected row visible in the launcher and Home Computer and Paper workspace switchers.
- `WallpaperLibrary.qml` owns the catalog, thumbnail queue and print details shared across picker openings.

## Local Contracts

- For Folio, Mosaic and Console, align Super tap and Super+Space with the start of the invoking bar. Align Super+D and Super+N with its end. Rotate the same rule for vertical bars. Cove centers all four menus on its notch. Keep Super+Tab independent of the bar.
- For Spine, attach dashboard, launcher, inbox and panel surfaces to the frame on their own display. Derive the join from the animated surface bounds and keep content inside the usable area.
- Use `MacTitleBar.qml` for each macOS floating window, including Settings, Appearance, Packages and the fallback file picker. Red invokes the owning close or cancel path. Yellow preserves the loaded window in `MacWindows.qml` for restoration. Green toggles full screen and double-clicking the title toggles maximization. Leave transient menus and panels undecorated.
- Keep the macOS title bar colors and sidebar icon colors in `Colours.qml`. Other desktop styles keep their own palettes and navigation.
- Use shared theme tokens and native themed controls for overlays, tooltips, fonts, and motion. Scope output state to the monitor that owns the surface.
- Keep `Colours` bound to the committed palette. Pass candidate colors through the preview's local `scheme` property, including shared controls.
- Keep fixed artwork, compositing and cursor preview colors in `Colours.qml` or the owning sprite palette. Check references and literal colors with `colour-lint`.
- `FocusSession.qml` shares a single timer between the launcher, bar and desktop. Preserve its original duration in milliseconds across pauses for progress displays. Accept older saved sessions with just a deadline or remainder.
- Warm up to nine existing 640-pixel posters around the active wallpaper after shell startup. Generate missing posters on demand with at most two workers, prioritizing the selection and sharing duplicate requests. Key print details by the versioned poster URI.
- Preserve launch lifetime independently of the dismissible UI. Use `AppLaunch` or `Quickshell.execDetached` as appropriate for commands that must survive dismissal.
- Restore inherited graphics, worker and codec settings in `AppLaunch` when the WSL shell launcher supplies private overrides.
- Give the Package Workbench's full update the `atlas-package-update` application ID so the compositor opens it in a floating terminal over the existing workspace.
- Keep the AI destination mapped to Hyprland workspace 10, Mango tag 10, and the named `ai` workspace on Niri and Umbriel. Use the shared workspace label and sparkle in each theme.
- Keep wrapped selections visible after the view lays out the latest rows and viewport size.

## Work Guidance

- Reuse common components and extend the applicable `qmldir` when adding registered components.

## Verification

- Run the color and motion checks for token changes and inspect the affected live themes.

## Child DOX Index

- [Bars and attached popouts](bar/AGENTS.md) covers `bar/`.
- [Launcher and menus](launcher/AGENTS.md) covers `launcher/`.
- [Atlas Settings](settings/AGENTS.md) covers `settings/`.
- [Dashboard and live controls](dashboard/AGENTS.md) covers `dashboard/`.
- [Notification inbox](centre/AGENTS.md) covers `centre/`.
- [Notification delivery](notifications/AGENTS.md) covers `notifications/`.
- [Session lock](lock/AGENTS.md) covers `lock/`.
