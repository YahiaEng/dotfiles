# Bars and attached popouts

## Purpose

Own the rail, dock, taskbar, and bar-attached popouts.

## Ownership

- `AtlasRail.qml` and `rail.js` lay out Folio, Mosaic, Cove, Console and Spine. `RailWorkspace.qml` owns workspace buttons. `SpinePage.qml` exposes compact controls. `SpineFrame.qml` owns the other three edges and `SpineJoin.qml` draws the drawer connection.
- `BarStyle.qml`, `BarRoles.qml`, `BarPlate.qml`, and `barshape.js` own geometry and styling. `PopoutController.qml`, `PopoutTrigger.qml`, and `SectionPopout.qml` own attachment and dismissal.
- `SpineDrawer.qml` owns the shared drawer layer for the active rail. `SpinePage.qml` owns its section layouts and `spine.js` owns motion and hit testing. `BarBattery.qml` supplies live UPower state to `BatteryGauge.qml` and `BatteryDetails.qml`.

## Local Contracts

- Route palette references under `bar/` through `BarRoles.qml`. Keep color values typed and preserve the shared battery contrast calculation.

- Use the rendered band edges in `Bar.menuPosition` and the shared `rail.js` placement calculation. Account for the exclusive zone once. Keep Folio flush and give the floating bands 8 px of clearance including their inset.
- Reuse the animated drawer for every adaptive bar. Keep Folio’s ruled pages, Mosaic’s compact cards, Console’s segmented meters and Cove’s rounded workspace list. Leave the frame join to Spine.
- Keep workspace selection independent of button size. Move the thin mark along the inward edge and preserve the remote monitor indicator even on compact Mosaic tiles.
- Mark the active Spine workspace, including AI, with a short 2 px accent line below the number or on the inward edge of a vertical bar. Keep workspace targets equally sized and selection-independent. Show the app name in the centered title.
- Center the Spine workspace title and its hover target on the output midpoint in either orientation. Allow for uneven frame insets and unequal groups. Elide or hide the title when it cannot fit safely.
- Start the adaptive bar highlight under the pointer. Glide between status buttons and fade in place on empty space or exit. Only an explicit pin keeps a selection outside the rail. Never use a compact drawer anchor as a hover target.
- Move the drawer immediately, filter rapid passes before swapping content and keep the previous page visible through the handoff. Release both pages and clear the input region on dismissal. A briefly retained layer must be inert.
- Share the charge indicator across all six Atlas bars. Honor entry visibility and device presence, distinguish charging from AC power and show low and critical levels at 30% and 15%. Keep charge changes independent of layout.
- Keep the pointer region aligned with the resting bar after idle reveal. Verify that a hover drawer opens and remains reachable after an idle hide and show cycle.
- Preserve the original Pacman capsules. On the other Atlas bars, size the controls for each output independently. Keep the active workspace and AI destination accessible, distinguish workspaces on other monitors and provide access to compacted controls.
- Keep hover opening, pointer travel into drawers and click-to-pin behavior. Spine wraps all four edges with one reservation per edge. Caelestia fixes the bar and rim at 60 and 10 px. Slim fixes them at 44 and 4 px. Adaptive aims to leave at least 94% of the screen usable, subject to the Slim minimum.
- Scale all five adaptive layouts from each output’s logical dimensions and orientation. Keep reservations stable when workspaces, drawers and window contents change.
- The macOS menu bar combines desktop actions with menus exported by the active application. Keep the AI destination and clock accessible. The Dock shares app artwork with Spotlight through `DockApps`, respects hidden pins and exposes Calendar, Settings, Downloads and Trash. Use a 36 px menu bar with 15 px labels at scale 1.
- Reserve Dock space unless the user selects auto-hide. Scale artwork around its bottom edge from a shared pointer position. Keep hit areas fixed and animate only the transition into or out of magnification. Offer minimized Atlas windows in both the Dock and Window menu.
- An attached popout follows its owning button and output. Dismiss conflicting popouts when another opens and handle output removal through the shell’s shared routing.
- Apply the selected layout and style consistently to keyboard and pointer openings. Pause work for hidden surfaces and the locked session.
- Keep a directly clickable AI workspace star in each theme's visible bar, including when the workspace is empty.

## Work Guidance

- Use Soft Glow across the adaptive Atlas bars and existing surfaced Pacman capsules. Keep Spine’s frame continuous with the rail in both orientations. Compare multiple palettes with the same layout and content.
- `BarRoles.qml` blends the selected sweep from `fantasy-gradients.json` or falls back to primary, secondary and tertiary. Keep the gradient distinct across a full output with readable accents and inverted Folio paper. Reuse the resolved stops in attached popouts. Map Spine drawers to the rail position at the seam and reflect the sweep inward. Check the live bar and drawer against the web preview.
- Implement bar widgets as themed QML capsules. Inspect actual layer bounds for clipping and exclusive-zone regressions.

## Verification

- Run `node hypr/.config/hypr/scripts/tests/atlas-rail-test.mjs` for responsive layouts and shortcut placement. Check hover, click, dismissal and shortcuts on both outputs, including opposite vertical placements.
- Verify Super tap and Super+Space separately, then Super+D and Super+N on each output. Check both ends of split and floating bars and the center of Cove.
- Record first entry, quick reversals, travel into the drawer and re-entry after dismissal. Check that the mark never crosses empty groups and the layer releases input when closed.
- Run `node hypr/.config/hypr/scripts/tests/bar-shape-test.mjs` and `node hypr/.config/hypr/scripts/tests/edgebar-path-test.mjs` for geometry changes.

## Child DOX Index
