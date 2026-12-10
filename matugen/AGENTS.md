# Matugen templates

## Purpose

Own the source templates for generated desktop and application colors.

## Ownership

- `.config/matugen/config.toml` maps templates to outputs. `.config/matugen/templates/` contains the actual templates.

## Local Contracts

- Both preset and wallpaper-derived palettes render through these templates. The theme engine stages and publishes their output.

## Work Guidance

- Check readable foreground, background, and selection pairs in light and dark variants. Use the theme engine’s staged render for isolated template changes.

## Verification

- Run `theme-engine/.config/theme-engine/theme-parity`.

## Child DOX Index
