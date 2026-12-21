# Bars and attached popouts

## Purpose

Own the rail, dock, taskbar, and bar-attached popouts.

## Ownership

- `BarStyle.qml`, `BarRoles.qml`, `BarPlate.qml`, and `barshape.js` own geometry and styling. `PopoutController.qml`, `PopoutTrigger.qml`, and `SectionPopout.qml` own attachment and dismissal.

## Local Contracts

- The macOS menu bar combines desktop actions with menus exported by the active application. Keep the AI destination and clock accessible. The Dock shares app artwork with Spotlight through `DockApps`, respects hidden pins and exposes Calendar, Settings, Downloads and Trash. Keep magnification inside the reserved area.
- An attached popout follows its owning button and output. Dismiss conflicting popouts when another opens and handle output removal through the shell’s shared routing.
- Apply the selected layout and style consistently to keyboard and pointer openings. Pause work for hidden surfaces and the locked session.
- Keep a directly clickable AI workspace star in each theme's visible bar, including when the workspace is empty.

## Work Guidance

- Implement bar widgets as themed QML capsules. Inspect actual layer bounds for clipping and exclusive-zone regressions.

## Verification

- Run `node hypr/.config/hypr/scripts/tests/bar-shape-test.mjs` and `node hypr/.config/hypr/scripts/tests/edgebar-path-test.mjs` for geometry changes.

## Child DOX Index
