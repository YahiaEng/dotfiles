# Niri session

## Purpose

Own the optional Niri profile and session integration.

## Ownership

- `.config/niri/config.kdl` owns bindings and session settings. `session-start` publishes the live environment; `super-tap.py` detects a short Super tap.

## Local Contracts

- Apply the Atlas Glass opacity rule to Spotify windows. The [Spotify package](../spotify/AGENTS.md) owns client styling.
- Keep the numbered and AI workspaces globally named. The theme engine owns the generated Niri colors.
- Float the ComfyUI setup and model dialogs.

## Work Guidance

- Select the profile with `./install.sh --niri`. Validate it before starting a nested or native session.

## Verification

- Use `niri validate -c` with the stowed profile and `hypr/.config/hypr/scripts/tests/atlas-session-layout.py`.

## Child DOX Index
