# Atlas Settings

## Purpose

Own the **Super+,** settings window, page navigation, search, and integrated system controls.

## Ownership

- `SettingsSurface.qml` shares the page host, layout picker and All pages index across Records, Workbench and Orrery. `RecordShelf.qml`, `RecordCover.qml`, `SettingsTracks.qml`, `TrackArtwork.qml`, `WorkbenchDesk.qml` and `SettingsDial.qml` own their visuals. The original sleeves, computer and dial art live in `../../assets/settings/`.
- `PageRegistry.qml`, `PageCompRegistry.qml`, and `RowIndex.qml` own page registration and indexing. `pages/` owns the actual controls.
- `SettingsInk.qml` derives readable navigation colors from the committed palette. Check selected labels on their actual backgrounds against a 4.5∶1 target.

## Local Contracts

- Default to Records. Retain the saved `b-side` key and its search aliases. Open Appearance on a fresh shortcut invocation. Honor explicit page links. The header and Appearance → Settings layout share `settings.layout` in Prefs. Keep the active page and providers mounted when switching layouts.
- Assign every registered slug to one of the six visual collections in `PageRegistry.qml`. Keep the All pages index, Ctrl+F and Alt+Left available in every layout. Search for attached displays by output name and audio outputs by device label.
- Keep the `NavRail.qml` search field stationary above a results panel sized to whole rows. Hide the shelf shortcuts while the index is open. Restore the query, selection and scroll offset with Alt+Left.
- Records uses real controls and retains Full page across track choices. Give complex tools, subpages and small panes the complete page without duplicate track lists. Reserve space below the sleeve captions using the active font metrics. Animate the three-bar spectrum only on the selected track while Settings is active and the index is closed. Respect Static artwork and reduced motion. The spectrum is decorative and uses no audio input.
- Keep Workbench's numbered labels and hit regions aligned with the illustrated parts. Orrery keeps a circular dial, six fixed destinations, distinct hover and selection and shortest-path travel. Preserve its four rings, six diamonds in gold bezels and moving diamond with a curved sweep. Keep orbit lines outside the rim and labels clear of the engraving.
- Keep Atlas Settings opaque. Use the page title picker for related pages when the Atlas track pane is absent. Match search entries to the visible labels and desktop conditions.
- Mount the latest page selection on the next event turn. Retire the previous page before painting its replacement. Bind navigation and artwork to the displayed page. Preserve search jumps and keyboard focus across page and subpage changes.
- On the Atlas Bar page, publish the default orientation through the theme engine. Store explicit display overrides by output name in `bar.outputOrientations`. **Use default** removes only that override. Show the frame selector only for Spine.
- Keep the macOS page background opaque for legibility, with a quiet header and a blue selected row. Target the Settings toplevel with the shared macOS controls. Restore the current page on **Super+,** after minimization and honor explicit page links. Keep login authorization visibility independent of minimization.
- Keep system controls such as audio, networking, and Bluetooth integrated with their existing providers. Preserve available controls when reorganizing pages.
- Use a consistent, practical default window size across the desktop styles. Keep row descriptions brief and put extra detail behind the shared themed help tooltip.
- Use the SDDM helper for the login theme catalog, live selection, and administrator-approved changes. Hide the login controls in Weaselway.
- Place the login theme picker under Appearance. Selecting a theme starts one graphical authorization and application flow.
- On Hyprland, expose **Kando theme** under Appearance and in search. Read Kando's configuration and use `atlas-kando set-theme` for changes. Release the Settings focus grab while the Kando menu is open so Escape returns to the same page.
- Keep the Settings page and its state intact while temporarily hiding its window and releasing its focus grab for login theme authorization.
- Start with All pages groups expanded and persist explicit group toggles through `settings.foldedGroups`. Search jumps can temporarily reveal a group.
- Open at 1200×800 logical pixels when the display has room. Keep the saved sidebar width across windows and themes, clamp it to leave room for the page, and keep single-pane navigation on narrow windows.
- Size the Sections button from its themed text and icon. Keep the label and icon centered and use the icon-only control on narrow pages.

## Work Guidance

- Exercise **Super+,**, the layout switch, a reopened window, search, direct action links and the sidebar divider. Preserve keyboard navigation and narrow-window usability.
- Inspect native-resolution PNG crops of text, tilted sleeves, the computer and dial edges. Keep filtered artwork and native text rendering scoped to Settings.
- Compare settled views and transition frames against the approved studies. Include light palettes, compact widths, real WSL displays and a contrasting window behind Settings.

## Verification

- Run `hypr/.config/hypr/scripts/settings-index-check` and verify the normal entry point for changed pages.

## Child DOX Index
