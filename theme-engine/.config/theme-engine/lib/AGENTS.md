# Theme generation and publication

## Purpose

Own the render pipeline, publication transaction, and application-specific adapters.

## Ownership

- `generate.sh` stages templates and appearance inputs. `publication.py` owns journal recovery and atomic publication. Terminal, font, motion, and application adapters own their rendered files.
- `codium_theme.py` stages VSCodium from the rendered mode, shell palette, typography and final Kitty colors. Full and partial renders rebuild the same settings. `codium_settings.py` merges managed keys into the user's JSONC.
- `luciole_theme.py` stages Luciole colors and the six file icon packs. `luciole_icon_art.py` contains the approved artwork and semantic marks. `luciole_platform_icons.py` draws the distinct Windows and macOS packs.

## Local Contracts

- Normalize legacy Atlas choices in `appearance.py` when reading saved selections and applying commands. Map vertical to vertical-right, bevel to folio, orbit to mosaic, notch to cove and split to console.
- Render `macos-light.json` only for the macOS desktop with its default `catppuccin-latte` selection. Use the same render path for previews and publication. Stage left-side GTK controls and Zen window button styling for macOS only. Preserve the user’s original GSettings `button-layout` across reapplications and reset an originally unset key when leaving macOS. Reapply with `theme-apply --desktop macos` to refresh all surfaces.
- Stage and inspect isolated template changes before deploying a generated file. Preserve saved mode, user-owned files, and rollback behavior across interrupted or concurrent applications.
- After publication, `reload.sh` calls `atlas-kando sync` on changes to the shell palette, typography or motion. Kando owns its editable settings outside the publication tree.
- Use the resolved terminal palette and selected typography for Kitty, Foot, and Starship. Keep the Paper and Ink color and opacity rules in the shared pipeline.
- Give each file, place, device, and state in an icon pack a distinct mark or silhouette at 16 px without relying on accent colors. MIME aliases for the same meaning resolve to the same drawing.
- Keep the approved materials and semantic colors with their desktop packs. The shared appearance mode selects Ink artwork for Paper in dark mode. The active palette supplies Luciole's chrome colors.
- Reapply the active icon selection through GSettings when the generated GTK settings change. `theme-apply --current` refreshes changed icon artwork through the shared publisher.

## Work Guidance

- Exercise partial and full renders when changing shared outputs. Verify the consumers that actually read the changed file.

## Verification

- Run `verify/theme-publication-test.sh` and `theme-parity`.
- Run `python verify/file-icon-packs-test.py` for icon lookup names and pairwise visual checks. Verify the active icon theme in Luciole and the FileChooser portal.

## Child DOX Index
