# Kando pie menu

## Purpose

Add a pointer-centered gesture menu to Atlas on Hyprland.

## Ownership

- `install.sh` installs the verified upstream Linux bundle into the user account.
- `.local/bin/atlas-kando` seeds the editable menu and updates the three Atlas themes from committed appearance state. Sources and Kando previews live under `.local/share/atlas-kando/`.
- Hyprland owns the menu window rule and shortcut. The theme engine calls the adapter after publication.

## Local Contracts

- Keep Parallax as the first-run default with Fleur and Switchboard selectable. Migrate Meridian, Raft and Relay in that order and keep the retired generated folders under `~/.config/kando/.atlas-retired/`. Preserve menu edits, chosen design and unrelated settings on sync.
- `atlas-kando set-theme NAME` changes the design for Atlas Settings. Kando's config owns the selection. Apply the committed palette, UI and mono fonts and reduced motion to the generated CSS as well as Kando's own animation settings.
- Keep generated Kando state outside Stow. Reuse Atlas launch helpers and IPC routes. Dismiss Kando before opening another surface.
- Tap left Alt to summon the menu. Use **Super+, → Appearance → Kando theme** to switch designs and **Ctrl+,** in Kando to edit actions. Keep the `atlas` shortcut ID for the portal.

## Work Guidance

- Test real Kando menu states on light and dark palettes. Check gesture directions and submenus in an isolated profile before changing defaults.

## Verification

- Run `python verify/kando-test.py`. Check the live shortcut registration with `hyprctl globalshortcuts`, left Alt tap, Alt combinations, Desktop → Themes and Escape.

## Child DOX Index
