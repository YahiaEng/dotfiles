# Mango session

## Purpose

Own the optional Mango profile and its session-time settings.

## Ownership

- `.config/mango/config.conf` holds the profile. The related user service and portal settings ship inside this Stow package.

## Local Contracts

- Apply the Atlas Glass opacity rule to Spotify windows. The [Spotify package](../spotify/AGENTS.md) owns client styling.
- Keep Atlas shortcut destinations and layout controls consistent with the shared shell routes.
- Float the ComfyUI setup and model dialogs.

## Work Guidance

- Select the profile with `./install.sh --mango`. Use a nested session for isolated shortcut or output tests.

## Verification

- Use `mango -p -c` with the stowed profile and `hypr/.config/hypr/scripts/tests/atlas-session-layout.py`.

## Child DOX Index
