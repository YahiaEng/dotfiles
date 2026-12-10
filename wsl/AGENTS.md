# Arch WSL2 and Weaselway

## Purpose

Own Windows viewer integration, display layout, input forwarding, and software-rendered compatibility.

## Ownership

- `install-stack` and `custom-weaselway-session` own setup and startup. `launch-desktop`, `windows-viewer.ps1`, and `display-layout.py` coordinate Windows monitors and Hyprland logical positions.
- Connectivity, touch, and GPU-specific helpers use the WSL profile selected by the installer.

## Local Contracts

- Keep viewer windows borderless at the selected monitor’s native size. Display and scale overrides follow Windows monitor identity.
- Use the live Hyprland Wayland socket for the daemon. Keep the Weaselway Qt multimedia compatibility path in the shared Quickshell launcher.
- `ARCH_WSL_TERMINAL=1` keeps an interactive local WSL shell terminal-only.

## Work Guidance

- Verify changes through the Windows viewer when available. Label simulated layouts and nested tests separately from physical input and display tests.

## Verification

- Use the WSL display-layout checks and the live Hyprland/Quickshell checks in the desktop handoff.

## Child DOX Index
