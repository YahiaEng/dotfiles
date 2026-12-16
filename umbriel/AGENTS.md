# Umbriel session

## Purpose

Own the optional Umbriel profile and session integration.

## Ownership

- `.config/umbriel/config.toml` declares bindings and workspace destinations. The shared workspace provider adapts them to Atlas.

## Local Contracts

- Apply the Atlas Glass opacity rule to Spotify windows. The [Spotify package](../spotify/AGENTS.md) owns client styling.
- Keep the native destination order **1, 2, 3, 4, 5, AI** in sync with the bar and overview.
- Float the ComfyUI setup and model dialogs. Switch to bar and overview destinations through the indexed, output-aware workspace command.

## Work Guidance

- Select the profile with `./install.sh --umbriel`. Exercise actual key presses when changing workspace destinations.

## Verification

- Use `umbriel config validate -c` with the stowed profile and `hypr/.config/hypr/scripts/tests/atlas-session-layout.py`.

## Child DOX Index
