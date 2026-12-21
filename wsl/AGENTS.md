# Arch WSL2 and Weaselway

## Purpose

Own Windows viewer integration, display layout, input forwarding, and software-rendered compatibility.

## Ownership

- `install-stack` and `custom-weaselway-session` own setup and startup. `launch-desktop`, `windows-viewer.ps1`, and `display-layout.py` coordinate Windows monitors and Hyprland logical positions.
- `install-touch` builds the Windows viewer with native touch, cursor and playback patches. Reuse cursor images by bitmap and hotspot, preserve physical pixel size, and keep the active cursor alive across shape changes. The private Aquamarine package under `system/atlas-cursor/` supplies the hotspot.
- Connectivity, touch, and GPU-specific helpers use the WSL profile selected by the installer.

## Local Contracts

- Keep PipeWire on Remote Desktop Audio. The viewer follows the Windows default playback endpoint and retries when it is temporarily unavailable. Leave microphone selection unchanged.
- Keep viewer windows borderless at the selected monitor’s native size. Display and scale overrides follow Windows monitor identity.
- Use the live Hyprland Wayland socket for the daemon. Keep the Weaselway Qt multimedia compatibility path in the shared Quickshell launcher.
- `ARCH_WSL_TERMINAL=1` keeps an interactive local WSL shell terminal-only.
- Start Hyprland in the session user's home directory so desktop shortcuts inherit it even when the system service starts in `/`.

## Work Guidance

- Verify changes through the Windows viewer when available. Label simulated layouts and nested tests separately from physical input and display tests.

## Verification

- Disconnect and reconnect Bluetooth headphones during playback and during silence. Verify the same viewer process plays through the Windows default device after each switch.
- Check pointer travel across text, links and plain backgrounds with tilt enabled. Inspect the active cursor plane’s `HOTSPOT_X` and `HOTSPOT_Y` using `modetest -M dxgdrm -p`.
- Use the WSL display-layout checks and the live Hyprland/Quickshell checks in the desktop handoff.

## Child DOX Index
