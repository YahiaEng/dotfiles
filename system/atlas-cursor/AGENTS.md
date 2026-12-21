# Pinned cursor renderers

## Purpose

Own compositor-specific builds and compatibility checks for Atlas cursor rendering.

## Ownership

- `aquamarine/` supplies the private WSL Hyprland backend. Keep Weaselway mode refresh and submit both DRM hotspot coordinates alongside each visible cursor shape. The stock compositor uses system libraries.
- `hyprland/`, `mango/`, `niri/`, `umbriel/`, and `wlroots/` hold the pinned sources and build recipes; `tests/` checks the protocol-facing artifacts.

## Local Contracts

- Keep the stock compositor recovery path available through the system launchers. SDDM lists only the customized sessions. Refresh its catalog after a native renderer install. Match the renderer build to its intended compositor version and ABI.

## Work Guidance

- Verify stand-alone installation before replacing an installed build or changing the session selector.

## Verification

- Run `tests/check-formats` and exercise the affected compositor in a nested session.

## Child DOX Index
