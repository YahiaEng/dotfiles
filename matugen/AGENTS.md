# Matugen templates

## Purpose

Own the source templates for generated desktop and application colors.

## Ownership

- `.config/matugen/config.toml` maps templates to outputs. `.config/matugen/templates/` contains the actual templates.

## Local Contracts

- Both preset and wallpaper-derived palettes render through these templates. The theme engine stages and publishes their output.
- The theme engine builds VSCodium settings from the shell palette and resolved terminal colors after template rendering. Keep that mapping in `lib/codium_theme.py`.
- Zen's Linux transparency setting gates the shared tint for chrome and transparent web content. Keep the compact sidebar readable over pages and preserve site backgrounds, private windows, fullscreen, and active letterboxing.

## Work Guidance

- Check readable foreground, background, and selection pairs in light and dark variants. Use the theme engine’s staged render for isolated template changes.

## Verification

- Run `theme-engine/.config/theme-engine/theme-parity`.

## Child DOX Index
