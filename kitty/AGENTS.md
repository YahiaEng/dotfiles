# Kitty terminal

## Purpose

Own the optional Kitty configuration and Kitty-specific integrations.

## Ownership

- `.config/kitty/kitty.conf` includes generated palette and font files. `codex_pointer.py` watches editable composer cells.

## Local Contracts

- Keep Kitty selectable from Settings and preserve Kitty-specific controls. Atlas manages its palette and font through the theme engine’s reload path.

## Work Guidance

- Verify real Kitty startup, themed font, and cursor behavior when changing the emulator config.

## Verification

- Launch from Settings with Kitty selected and inspect the relevant surface on the affected theme.

## Child DOX Index
