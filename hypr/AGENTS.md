# Hyprland package

## Purpose

Own the Hyprland configuration and shared desktop command entry points.

## Ownership

- `.config/hypr/hyprland.lua` loads the Lua profile. `.config/hypr/config/` owns bindings, window placement, and output settings.

## Local Contracts

- Apply the Atlas Glass opacity rule to Spotify windows. The [Spotify package](../spotify/AGENTS.md) owns client styling.
- The native and Weaselway paths share the profile. Accept logical coordinates, `auto-down` and `auto-right` from the Weaselway display handoff. Preserve the preferred viewer mode and per-output scale.
- Keep the full package-update terminal centered, floating, and sized within the active output.
- Keep the ComfyUI setup and model dialogs centered and floating.
- Spine animates its opaque drawer in Quickshell. Keep the `quickshell-barspine` layer free of compositor animation and blur after the shell-wide rules.
- Direct Super+W on software rendering uses `quickshell-film`. Keep its blur and compositor animation disabled after the shell-wide rules. Other launcher routes retain their usual effects.
- Start the [Kando service](../kando/AGENTS.md) with Hyprland. On left Alt tap, activate `menu.kando.Kando:atlas` after the release event. Preserve Alt chords and Super tap. Align the menu with the output origin even when a bar reserves space. Center the editor separately with room for its three panes.

## Work Guidance

- Use current Lua dispatchers through `hyprctl eval` for live checks. Edit the Stow source, then verify that the running compositor accepted it.

## Verification

- Run `hyprctl configerrors` and the relevant keybind or window rules test.

## Child DOX Index

- [Desktop commands and diagnostics](.config/hypr/scripts/AGENTS.md) covers `.config/hypr/scripts/`.
