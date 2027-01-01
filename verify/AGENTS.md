# Reproduction and integration checks

## Purpose

Provide isolated gates for installing, stowing, and exercising the desktop.

## Ownership

- `container-run.sh` scaffolds verification. `theme-publication-test.sh`, `appearance-live-test.sh`, and `bar-visibility-test.sh` cover shared theme and shell behavior.
- `theme-publication-test.sh` also checks VSCodium mode, syntax contrast, terminal palette transitions and preservation of user settings across full and partial publications.
- `theme-preview-test.sh` uses Matugen in a disposable home to check palette reuse, input changes, missing wallpaper and recovery from damaged cache entries.
- `notification-pipeline-test.sh` checks Codex idle resume, replacement after expiry, suppression, popup delivery and history on a separate Wayland session and user bus.
- `sound-packs-test.py` uses FFmpeg and NumPy to decode the sound packs, compare cues within each pack, and verify system theme event links.
- `file-icon-packs-test.py` uses librsvg and Pillow to check published names, symbol containment, contrast, compact sizes, and the distinction between corresponding Windows and macOS icons.
- `sddm-themes-test.py` checks the login theme and session catalogs, SDDM configuration precedence, graphical authorization handoff, publication, and failure recovery with a disposable filesystem.
- `checkpoint-updates-test.py` uses a disposable system tree to check checkpoint reuse within a full Paru update, independent transactions, and replacement of an unusable checkpoint.
- `spotify-test.py` checks fresh Spicetify application, cache reuse, package replacement and fallback in a disposable home.
- `kando-test.py` checks pie menu setup, legacy theme migration, design selection, Atlas actions, palette and motion reloads and preservation of local edits in a disposable home.
- `zen-first-run-test.sh` uses a disposable home and the installed Zen binary to verify a normal launch after fresh profile setup.
- `atlas-wsl-profile.py --live` measures the running Weaselway Hyprland session. It needs Python evdev and writable uinput. Leave the unlocked desktop idle while it opens Overview and the wallpaper gallery using shortcuts and dismisses them through IPC.
- `wsl-viewer-test.sh` exercises the viewer launcher's retry limit, log rotation, cancellation and switch lock with stand-ins for both desktops.
- `python verify/wsl-layout-test.py` checks Weaselway placement during simulated mode changes, including a one-pixel Windows offset, fractional scaling and fixed layouts.
- `wsl-audio.py` checks real-time scheduling and 1,000 PipeWire cycles by default with the viewer connected. Use `--cycles` for longer workloads and `--stream` with the exact node name from `pw-top` to include a continuous playback client. It does not record sound or change playback.

## Local Contracts

- Keep verification state disposable and record which hardware, environment, and application entry point were tested.

## Work Guidance

- Use the VM guide in `VERIFICATION.md` for scenarios that require a fresh Arch boot or privileged changes.

## Verification

- Run the matching shell or Python checks from the checkout and verify the documented entry point.
- Compare Atlas profiles on the same display and workload. Map latency ends at Hyprland's layer event. PSS is sampled at the end of each phase.

## Child DOX Index
