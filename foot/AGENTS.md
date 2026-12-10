# Foot terminal

## Purpose

Own the stowed Foot configuration used by the default Atlas terminal launcher.

## Ownership

- `.config/foot/foot.ini` owns fixed terminal settings and includes the committed theme appearance.

## Local Contracts

- New windows read `~/.local/state/theme/foot-appearance.ini`. The theme engine owns colors, font, and native background opacity.

## Work Guidance

- Use **Super+Return** and **Settings → Apps → Terminal** when verifying the default launch. Preserve the compositor app ID and normal window placement.

## Verification

- Run `foot --check-config` and verify a fresh themed window.

## Child DOX Index
