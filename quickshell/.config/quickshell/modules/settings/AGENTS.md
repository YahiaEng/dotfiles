# Atlas Settings

## Purpose

Own the **Super+,** settings window, page navigation, search, and integrated system controls.

## Ownership

- `PageRegistry.qml`, `PageCompRegistry.qml`, and `RowIndex.qml` own page registration and indexing. `pages/` owns the actual controls.

## Local Contracts

- Mount the latest sidebar selection on the next event turn. Keep a single active page and let its content appear without waiting for an exit animation. Preserve search jumps and keyboard focus across page and subpage changes.
- On the Atlas Bar page, publish the default orientation through the theme engine. Store explicit display overrides by output name in `bar.outputOrientations`. **Use default** removes only that override. Show the frame selector only for Spine.
- Keep the macOS page background opaque for legibility, with a quiet header and a blue selected row. Target the Settings toplevel with the shared macOS controls. Restore the current page on **Super+,** after minimization and honor explicit page links. Keep login authorization visibility independent of minimization.
- Keep system controls such as audio, networking, and Bluetooth integrated with their existing providers. Preserve available controls when reorganizing pages.
- Use a consistent, practical default window size across the desktop styles. Keep row descriptions brief and put extra detail behind the shared themed help tooltip.
- Use the SDDM helper for the login theme catalog, live selection, and administrator-approved changes. Hide the login controls in Weaselway.
- Place the login theme picker under Appearance. Selecting a theme starts one graphical authorization and application flow.
- On Hyprland, expose **Kando theme** under Appearance and in search. Read Kando's configuration and use `atlas-kando set-theme` for changes. Release the Settings focus grab while the Kando menu is open so Escape returns to the same page.
- Keep the Settings page and its state intact while temporarily hiding its window and releasing its focus grab for login theme authorization.
- Start with sidebar groups expanded and persist explicit group toggles through `settings.foldedGroups`. Search jumps can temporarily reveal a group.
- Open at 1200×800 logical pixels when the display has room. Keep the saved sidebar width across windows and themes, clamp it to leave room for the page, and keep single-pane navigation on narrow windows.
- Size the Sections button from its themed text and icon. Keep the label and icon centered and use the icon-only control on narrow pages.

## Work Guidance

- Exercise **Super+,**, search, direct action links, and the sidebar divider. Preserve keyboard navigation and narrow-window usability.

## Verification

- Run `hypr/.config/hypr/scripts/settings-index-check` and verify the normal entry point for changed pages.

## Child DOX Index
