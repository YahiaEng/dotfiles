# Arch WSL2 and Weaselway

## Purpose

Own Windows viewer integration, display layout, input forwarding, and software-rendered compatibility.

## Ownership

- `install-stack` and `custom-weaselway-session` own setup and startup. `launch-desktop`, `windows-viewer.ps1`, and `display-layout.py` coordinate Windows monitors and Hyprland logical positions.
- The root installer copies `weaselwayd-scheduling.conf`, `quickshell-scheduling.conf` and `gvfs-metadata-scheduling.conf` into the corresponding user service drop-in directories as `40-atlas-scheduling.conf`.
- `install-touch` builds the Windows viewer with native touch, cursor and playback patches. Reuse cursor images by bitmap and hotspot, preserve physical pixel size, and keep the active cursor alive across shape changes. The private Aquamarine package under `system/atlas-cursor/` supplies the hotspot.
- Connectivity, touch, and GPU-specific helpers use the WSL profile selected by the installer.
- `install-codex-clipboard` installs `codex-clipboard` under `/usr/local/libexec` and links it as `/usr/local/bin/powershell.exe` for Codex's system helper lookup. Preserve existing third-party adapters.

## Local Contracts

- Keep PipeWire on Remote Desktop Audio. The viewer follows the Windows default playback endpoint and retries when it is temporarily unavailable. Leave microphone selection unchanged.
- Use RTKit for PipeWire data threads and give Weaselway extra CPU weight during contention. Set an explicit Quickshell weight so graphical applications compete by scope. Cap CPU only for the GVFS metadata service. Keep build and application settings independent of desktop scheduling.
- Keep viewer windows borderless at the selected monitor’s native size. Display and scale overrides follow Windows monitor identity.
- Use the live Hyprland Wayland socket for the daemon. Keep the Weaselway Qt multimedia compatibility path in the shared Quickshell launcher.
- Copy Codex text selections to the Linux clipboard for **Ctrl+V** and history. Let Weaselway share them with Windows. Match only the Codex UTF-8 text writer on a live Linux desktop socket. Pass image requests, WSLg, terminal-only sessions and all other commands to Windows PowerShell.
- `ARCH_WSL_TERMINAL=1` keeps an interactive local WSL shell terminal-only.
- Start Hyprland in the session user's home directory so desktop shortcuts inherit it even when the system service starts in `/`.

## Work Guidance

- Verify changes through the Windows viewer when available. Label simulated layouts and nested tests separately from physical input and display tests.

## Verification

- Disconnect and reconnect Bluetooth headphones during playback and during silence. Verify the same viewer process plays through the Windows default device after each switch.
- Check pointer travel across text, links and plain backgrounds with tilt enabled. Inspect the active cursor plane’s `HOTSPOT_X` and `HOTSPOT_Y` using `modetest -M dxgdrm -p`.
- Use the WSL display-layout checks and the live Hyprland/Quickshell checks in the desktop handoff.
- Verify scheduling after a fresh WSL start before restarting audio services. Run `python verify/wsl-audio.py` with the viewer connected during playback under load. An active RTKit service alone does not confirm real-time scheduling. Check actual listening separately. Restarting PipeWire can leave Zen playing without a stream until a pause, resume or seek reconnects it.
- After Codex updates, verify a drag selection reaches `wl-paste`, Foot **Ctrl+V**, clipboard history and Windows. Check the writer arguments against the installed release when the adapter stops matching.

## Child DOX Index
