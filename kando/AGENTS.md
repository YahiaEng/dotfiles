# Kando pie menu

## Purpose

Add a pointer-centered gesture menu to Atlas on Hyprland.

## Ownership

- `install.sh` installs the verified upstream Linux bundle into the user account.
- `.local/bin/atlas-kando` seeds the editable menu and updates the three Atlas themes from committed appearance state. Sources and Kando previews live under `.local/share/atlas-kando/`.
- Hyprland owns the menu window rule and shortcut. The theme engine calls the adapter after publication.

## Local Contracts

- Keep Meridian as the first-run default with Raft and Relay selectable. Preserve the user's menu edits, chosen design and unrelated Kando settings on subsequent syncs.
- Keep generated Kando state outside Stow. Reuse Atlas launch helpers and IPC routes. Dismiss Kando before opening another surface.
- Tap left Alt to summon the menu. Use Ctrl+, in Kando to select a theme or edit actions. Keep the `atlas` shortcut ID for the portal.

## Work Guidance

- Test real Kando menu states on light and dark palettes. Check gesture directions and submenus in an isolated profile before changing defaults.

## Verification

- Run `python verify/kando-test.py`. Check the live shortcut registration with `hyprctl globalshortcuts`, left Alt tap, Alt combinations, Desktop → Themes and Escape.

## Child DOX Index
