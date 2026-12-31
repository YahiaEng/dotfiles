# Desktop handoff and verification record

This record preserves the previous handoff, including accepted work and pending checks. Its dated observations reflect the sessions that produced them. The [root DOX contract](../AGENTS.md) and its child documents carry current working instructions.

## December 31, 2026 handoff

- **Resume with WSL audio scheduling.** `9655cc64` is on `main`. On the December 30 boot, RTKit was active but `python verify/wsl-audio.py` failed its scheduling check on December 31. Both `pipewire` and `pipewire-pulse` had `data-loop.0` threads in class `TS` at nice −11. Both ran at `RR` priority 20 after the December 29 service restart. The earlier claim that the full fix persisted was premature.
- **What persisted.** All three installed scheduling drop-ins matched the checkout. The live CPU weights were 300 for Weaselway, 100 for Quickshell and 10 for GVFS metadata. GVFS retained its quarter-core quota and 128 MiB soft memory threshold. Hyprland was driving Virtual-1 at 1920×1200 and Virtual-2 at 1920×1080, both 60 Hz at scale 1.
- **Evidence and next check.** `pw-top -b -n 2` showed two accumulated sink errors and four forwarding errors. No playback application was active at that sample. The scheduling check exited before profiling, so these counts do not establish fresh dropouts. Compare PipeWire and RTKit startup logs before restarting services. Recheck scheduling after a fresh WSL start, then run `python verify/wsl-audio.py` during playback and a real build. Confirm sound in the Windows viewer. No services were restarted during this handoff.
- **Preserve other work.** The Gradle build belongs to another Codex session. The December 29 priority changes applied only to the running daemons. No persistent Gradle worker limit was selected. The pre-existing edit to `vscodium/.local/share/applications/claude-code-url-handler.desktop` remains outside these commits.
- **Other work on main.** `afa13d29` routes Codex text to the Linux clipboard and retains Windows sharing. `48d3bd37` and `6bcab0f9` cover the macOS theme, Dock and window controls. See the dated checks below for coverage and limitations.

The original December 3 checks used Hyprland 0.57.2, Quickshell 0.3.2, Fastfetch 2.71.0 and Kitty 0.51.1. Dynamic cursors were verified on physical Arch and Weaselway on Arch WSL2.

## December 29 WSL responsiveness and audio

- Arch WSL2, eight vCPUs, Hyprland 0.57.2, Weaselway Virtual-1, 1920×1200 at 60 Hz and scale 1. During lag the CPUs were 98% busy. Gradle used nearly six cores and GVFS metadata used one core and 969 MiB RSS. RTKit was missing. The sink and forwarding stream had accumulated 2 and 62 errors respectively.
- Installed RTKit and reconnected Zen after restarting the user audio services. Both PipeWire data loops ran at real-time priority 20. The user confirmed clear playback. Sink and microphone levels remained at 45% and 100%. The current Gradle and Kotlin daemons were reniced to 7 without stopping the other Codex session or editing its project.
- The WSL service drop-ins give Weaselway CPU weight 300, Quickshell weight 100 and GVFS metadata weight 10, a quarter-core quota and 128 MiB soft memory threshold. Verified live cgroup values after removing temporary overrides. Restarted only the metadata service within GVFS, confirmed a metadata write and read, and saw RSS settle near 7 MiB.
- With eight CPU workers and Zen active, 750 measured cycles had no new xruns on the sink, forwarding stream or Zen. Forwarding p99 completion was 0.53 ms. A separate 5,600-cycle sample and `python verify/wsl-audio.py` also passed. Weaselway logged 293–297 frames per five seconds during the playback load test. Checked the full, core-only and gaming-only installer plans and user unit validity.
- A subsequent Gradle burst produced two more forwarding errors and five Zen errors. Setting an explicit Quickshell weight enabled CPU scheduling between the browser, shell and terminal scopes. With 12 busy workers and a silent playback stream, the next 1,100 cycles had zero new errors and Weaselway sent 299–300 frames per five seconds.
- Measurements end at the Linux audio bridge and frame sender. Repeating the same Gradle burst, long-session recurrence, a cold boot and Windows Bluetooth transport timing remain unverified.

## December 24 Codex clipboard on WSL

- Codex CLI 0.180.0 uses Windows writers first on WSL. Full WSL setup runs `wsl/install-codex-clipboard`. Its Linux PowerShell adapter sends the exact Codex text-copy request to `wl-copy` so Weaselway can share the regular Linux clipboard.
- On the live Arch WSL2 Hyprland session, sent terminal mouse events to select a marker in a fresh Codex PTY. Confirmed the marker in `wl-paste`, cliphist and Windows `Get-Clipboard`. Restored the previous clipboard text on both sides and removed the marker from history.
- Repeated the drag on isolated headless Sway. Verified **Ctrl+V** in a fresh Foot window, cliphist capture and unchanged primary selection. Tested Unicode and multiline input with isolated helper fixtures, including WSLg, missing displays and unrelated caller and command fallback. Checked real PowerShell passthrough, repeat installation, shell syntax and the WSL plan. Physical input and Windows image paste remain unverified.

## December 21 macOS controls and Dock response

- On Arch WSL2 with Weaselway, Hyprland 0.57.2 and Virtual-1 at 1920×1200, 60 Hz and scale 1, verified the menu bar reserves 36 px with 15 px labels. The visible Dock reserves 88 px including its margin. Settings → Bar → Auto-hide bottom bar remains optional.
- `modules/bar/AtlasDock.qml` now scales fixed artwork from the pointer position. In three repeated hover captures, the Applications icon first reached full height at 99–167 ms (median 101 ms), previously 233–267 ms (median 266 ms). The roughly 33 ms capture interval limits precision. This measures visible zoom completion within Linux, excluding Windows viewer latency. Inspected a pointer sweep and the utility icons.
- Tested **Super+,** for Settings, **Super+I** for Appearance and **Super+P** for Packages. Verified three successive Settings minimize, Dock restore and single-click close cycles, Window menu restoration, full screen and return, title double-click maximization and Packages shortcut restoration. Exercised fallback picker cancellation in an isolated Quickshell instance. The normal portal uses Luciole.
- Checked GTK 3 and 4 header bars, both main and Little Zen windows in an isolated profile, and restoration of unset and customized GTK layouts on a private D-Bus session. Reapplied macOS. Existing Zen profiles pick up generated chrome after restart. External app button behavior depends on the client and compositor. Luciole and undecorated terminals retain their own chrome.
- Both bar suites, color and motion lint, Settings index, keybind and Quickshell checks, 2,241 theme parity checks and isolated publication passed. Native displays, additional scales, the fallback through a real portal failure and end-to-end Windows pointer latency remain unverified.

## December 21 macOS desktop

- The [macOS 27 Golden Gate reference](https://www.apple.com/os/macos/) informed the Atlas desktop. `modules/bar/` provides the Dock, menu bar and Control Center. Spotlight, Settings, the eleven original cues, cursor artwork, motion and Luciole file colors and gradients share the macOS selection. The default light surface is `#e1e5eb` with `#1b2028` text.
- Applied with `theme-apply --desktop macos` on Arch WSL2, Weaselway, Hyprland 0.57.2, Virtual-1 at 1920×1200, 60 Hz, scale 1. Inspected live menu and Dock captures, a hover frame sequence, Spotlight, Control Center, Calendar, Luciole Home, Downloads and Trash, and Super+comma → Input → Cursor. Tested Settings dismissal with its red control.
- Passed theme parity (2,241), isolated publication, GTK stylesheet parsing, sound comparisons (550), file icon and cursor format tests, both bar geometry suites, Settings index, color and motion lint, keybind and Quickshell checks.
- Linux clients own their window chrome and exported actions. Luciole retains its own toolbar and tabs. Apple sound recordings and the macOS compositor are outside this implementation. Native hardware, other display scales and application-specific exported menus still need live review.

## December 21 WSL2 playback

The Windows viewer played through Realtek speakers while the Sony WF-1000XM5 was the default. Native Windows playback also failed with AUDCLNT_E_ENDPOINT_CREATE_FAILED. The user confirmed recovery. The viewer built by `wsl/install-touch` now selects the current WinMM endpoint and bounds retries. A Windows silent playback harness passed simulated device failures, switching and resume. A fresh physical Bluetooth cycle with the final build remains unverified.

## December 21 WSL2 terminal startup

On Weaselway with Hyprland 0.57.2 at 1920×1200, 60 Hz, Super+Return opened Fish as `yahia` in `/`. The system service started Hyprland there. `wsl/custom-weaselway-session` now enters `$HOME` before starting the compositor. `hypr/.config/hypr/scripts/atlas-terminal` handles existing Weaselway sessions launched from `/`.

Two live Super+Return checks opened Fish in `/home/yahia`. Direct Foot launches preserved explicit directories including `/` and the inherited directory for commands. All 13 keybind checks passed and Hyprland reported no configuration errors. The installed session wrapper passed a stand-in compositor check from `/`. Confirm the real compositor's working directory after the next session start.

## December 21 WSL2 cursor checks

On Atlas Hyprland, Virtual-1 at 1920×1200, Linux scale 1 and Windows scale 150%, the user confirmed that disabling Facet tilt removed stutter. With tilt restored, [viewer caching](../wsl/weaselway-viewer-cursor.patch) improved travel over a single surface. The user still observed jumps across interactive controls. A test window alternated text, default and link cursors. DRM reported zero for both hotspot properties even when the compositor offset the image.

The [private Aquamarine backend](../system/atlas-cursor/aquamarine/PKGBUILD) sets both hotspot properties. Its standalone build loaded in nested Hyprland. The existing nested exit signal 11 recurred. Both cursor format checks passed at six sizes. The patched viewer built and ran on Windows.

After restart, the live compositor loaded the private backend. With the Windows viewer focused, a synthetic sweep crossed a GTK window with arrow, link and text regions. DRM reported (4, 3) for the arrow, (12, 4) for the link, (16, 16) for text and (32, 16) during tilt. All 320 Windows samples showed a visible 64×64 cursor with a stable (32, 32) hotspot. The text cursor appeared on all nine entries. Physical mouse feel and mixed-DPI travel remain unverified.

## December 21 WSL2 verification

Checked the December 16 changes through `4f7bac86` on Atlas Hyprland and Weaselway, Virtual-1 at 1920×1200 and scale 1. All 151 install plan entries were present after installing Spicetify 2.46.7 and restowing Spotify. The [Spotify test](../verify/spotify-test.py) passed. The desktop entry launched the private Wayland client with matching Atlas Glass CSS. Inspected the rendered library and home panels.

Super → Apps displayed All Apps, Custom app and YouTube. The [website app helper](../hypr/.config/hypr/scripts/atlas-web-app) opened a floating form and rendered a local HTTP page from a disposable registry. All four registry tests passed.

Mango was absent. A temporary copy of the [notification pipeline](../verify/notification-pipeline-test.sh) used nested Hyprland and a private bus. Both runs passed all six themes, idle resume, replacement after expiry, inbox and suppression checks. The nested compositor reported signal 11 on exit, also reproduced with an empty Lua session without Quickshell. The live desktop continued with zero Quickshell or Weaselway restarts.

## December 16 notification delivery

Five of the last ten Codex completions arrived during idle bar hiding, with more than the configured 10 seconds before activity resumed. This explains a way to miss a popup without losing its inbox record. The prior log did not record individual popup decisions. The Codex hook now marks completions so `NotifCard.qml` pauses expiry while idle or in the screensaver. `NotifServer.qml` logs suppression reasons without message content. Changed replacement messages also get a new popup after expiry, retaining one history entry.

In isolated Hyprland with Pixel Quest, two tiled terminals, 1280×720 and 100% scale, the real hook's card remained after 12 seconds idle and 8.7 seconds after resume. It expired by 10.7 seconds after resume and appeared once in Super+N. Checked replacement after expiry on native Hyprland at 2560×1440 and 100%. The Mango pipeline passed all six themes including separate idle, replacement and suppression checks. All 62 Quickshell doctor self-tests passed. Captures are under `~/.cache/atlas-live-review/notif-consistency/{actual/hyprland,resume}/`. A missed fresh completion while continuously active was not reproduced.

## December 16 Spotify and Spicetify

The shared install plan includes Spotify and `spicetify-cli`. The [Spotify launcher](../spotify/AGENTS.md) applies Atlas Glass on first launch and rebuilds from new package archives. On native Hyprland at 2560×1440 and 100%, launching `spotify.desktop` through Atlas opened Spotify 1.3.12.2781 on Wayland with Spicetify 2.46.7. Inspected translucent panels, library, recommendation cards and playback controls. The final launch preserved the separate Marketplace backup. Capture at `~/.cache/atlas-live-review/spotify/live.png`.

The disposable Spotify test exercised the installed CLI, first launch preparation without preferences, cache reuse, simulated archive replacement and an injected failure. Hyprland reported no configuration errors. Mango, Niri and Umbriel passed configuration and session layout checks. Optional compositor appearance, a full fresh OS install and future upstream compatibility remain unverified.

## December 16 website apps

Tapping Super and choosing Apps opens the shared `MenuTree.qml` list. In isolated Hyprland with Pixel Quest at 1280×720 and 100%, All Apps opened the installed launcher. Custom app opened a centered floating form, rejected a file URL, and saved a corrected local HTTP address. After a Quickshell restart, Atlas Test, YouTube and zebra appeared in order. `hypr/.config/hypr/scripts/atlas-web-app` opened the local page and YouTube in separate WebKitGTK windows. Captures are in `~/.cache/atlas-live-review/web-apps/hyprland/`. The four registry tests, Hyprland shortcut suite and 62 Quickshell doctor checks passed. Sign-in and video playback remain untested.

## December 15 Atlas performance on WSL2

Measured on Atlas Hyprland, Weaselway Virtual-1 at 1920×1200, scale 1, 60 Hz, eight vCPUs and llvmpipe. Foot and its terminal activity stayed visible. Each comparison started a fresh shell, sampled eight seconds without input, then opened each surface once before six measured shortcut cycles. CPU percentages cover Quickshell alone with one core equal to 100%. Latency runs from key press to the Hyprland layer event. Windows display latency was outside this measurement.

| Measure | Original | Tuned |
| --- | ---: | ---: |
| No-input CPU | 7.37% | 6.00% |
| Overview cycle CPU | 20.58% | 18.27% |
| Overview warm median | 66.2 ms | 64.9 ms |
| Gallery cycle CPU | 132.52% | 56.91% |
| Gallery warm median | 194.5 ms | 139.6 ms |
| Gallery end PSS | 1,077 MiB | 576 MiB |

The [gallery tile](../quickshell/.config/quickshell/modules/launcher/WallpaperTile.qml) loads the original still for the settled selection and uses thumbnails on the sides. The [WSL shell launcher](../hypr/.config/hypr/scripts/quickshell-launch.sh) defaults to two software renderer workers. In separate Qt timing runs over Dashboard, Apps, Overview and the gallery, 34 of 410 panel renders exceeded 16 ms with two workers versus 60 of 406 with eight. The trace measures render duration. It cannot count dropped frames. First opens varied and did not consistently improve. End PSS includes temporary allocations and falls after dismissal.

Repeat with `python verify/atlas-wsl-profile.py --live` on the unlocked desktop. The [profiler](../verify/atlas-wsl-profile.py) confirmed a 140.3 ms warm gallery median and 55.28% CPU across another six cycles. Super+W, Right, Left and Escape showed both selected cards and dismissed the gallery without applying a wallpaper. Recheck worker tuning on high-DPI and multi-monitor systems.

## December 15 Arch WSL2 installation

Verified the existing Weaselway installation on Virtual-1 at 1920×1200 and 100%. The installer created a baseline and package checkpoints, verified all 150 package entries, and refreshed Windows shortcuts. The initial package transaction downgraded Quickshell. Restored the compatible 0.3.2-1.1 build from the checkpoint and verified all 123 files and Qt compatibility. The updated installer leaves installed Quickshell to the full upgrade. Fresh and repeat Stow checks covered the terminal and D-Bus links. The live shell opened Foot, the gallery, Settings and Overview.

The interrupted renderer build resumed with makepkg using the prepared sources. The installed WSL launcher selected Atlas Hyprland 0.57.2-3 in a nested session. The full configuration parsed successfully. After reboot, the Windows FreeRDP viewer responded and Atlas Hyprland started on Virtual-1 at 1920×1200 and scale 1 with no configuration errors. Super+W rendered the wallpaper preview, Super+Tab displayed 11 Overview tiles and Super+Comma opened Settings. Quickshell and Weaselway recorded zero restarts.

FreshClam failed at boot because WSL masked global tmpfiles setup and /run/clamav was missing. The [WSL drop-in](../system/etc/systemd/system/clamav-freshclam.service.d/20-wsl-runtime.conf) applied the packaged directory rule during service startup. Starting with the directory absent succeeded and all three databases were current. A subsequent cold boot with the drop-in remains untested.

The Hyprland comparison passed on the live profile and rejected altered options, a different mouse binding and the wrong profile. Color, motion and Settings index checks passed. The obsolete animation cache moved to `~/.local/state/atlas-shell/fastfetch-legacy-20261215`. [Installer](../install.sh) · [Stow](../stow.sh) · [Checkpoint helper](../system/usr/local/bin/arch-checkpoint) · [Hyprland comparison](../hypr/.config/hypr/scripts/hypr-equivalence-check) · [Shared colors](../quickshell/.config/quickshell/modules/Colours.qml)

## December 15 ComfyUI window and menu navigation

**Open ComfyUI** launches one WebKitGTK window on the AI workspace with its own browser data. The same launcher action presents the existing window on a second launch. Civitai imports and the models folder remain available from the AI menu and search. The menu omits the dedicated Pony entry. Verified the workflow canvas and repeat launch on physical Hyprland workspace 10 on DP-1 at 2560×1440 and 100%. A workflow fixture exported through the window's native file chooser on isolated Mango. Native and WSL installation plans include WebKitGTK. The WSL window still needs a live check. [ComfyUI launcher](../hypr/.config/hypr/scripts/atlas-comfyui)

The user approved the [AI icon preview](https://atlas-ai-icon-preview.nuttyspice512.chatgpt.site/menu-comparison.png) for all six themes and the Paper Ink variant in `b3270a92`. The AI menu and command search use eight brand drawings in each desktop's own symbol style. Home Computer uses its shared polygon renderer. Pixel Quest uses the same tile as the neighboring rows. Atlas, Windows, macOS, Paper, and Ink follow the active symbol color and selection state. The AI workspace and ComfyUI actions use the shell's native symbols. Checked the AI submenu, ComfyUI submenu, and Claude search on isolated Mango at 1280×720 and 100% with the six desktop presets and Ink. Pixel Quest's main menu scrolled to the selected first and last rows after wrapping in both directions. In isolated Hyprland, opened Super+Tab in Home Computer and Paper and verified both wrap directions in the workspace and window lists, including selection of the empty AI workspace as the panel shrank. Captures are under `~/.cache/atlas-live-review/ai-window/`. [AI artwork contract](../quickshell/.config/quickshell/modules/launcher/icons/AGENTS.md)

## December 14 Atlas AI workspace and ComfyUI

The AI workspace star stays visible in the six desktop themes, including Paper's Ink palette. It opens Hyprland workspace 10, Mango tag 10, or the named Niri and Umbriel workspace. The workspace overviews use the same glyph. Umbriel's shell actions send the workspace index together with the output.

Open **AI → ComfyUI** in the main menu or search for **Open ComfyUI**. First launch installs ComfyUI v0.48.0 and its isolated Python runtime. Use **Add a Civitai model** to paste a model page or direct download link from `civitai.com` or `civitai.red`, and **Stop ComfyUI** to release its GPU memory. The importer verifies SafeTensors with the published SHA-256 and resumes partial files. It accepts an API key in a masked prompt when Civitai requires one. Models, workflows, and outputs live under `${XDG_DATA_HOME:-$HOME/.local/share}/atlas-comfyui`. [ComfyUI source](https://github.com/Comfy-Org/ComfyUI/releases/tag/v0.48.0)

**Home → ComfyUI Models** opens the model library for manual downloads. The searchable **Open models folder** action opens that library in the default file manager. Verified the launcher action in Luciole on physical Hyprland with Pixel Quest at 2560×1440 and 100%. Isolated checks covered repeat opens, a custom data directory, and an existing home folder at the shortcut name.

**Extensions** in ComfyUI opens Manager. Atlas installs Manager 4.6 from ComfyUI v0.48.0's pinned requirements on first setup or the next cold launch of an existing installation. The live upgrade reused the existing Python and CUDA environment, opened the Extensions panel, and retained the existing checkpoints in ComfyUI's model list. [Upstream Manager setup](https://github.com/Comfy-Org/ComfyUI/blob/v0.48.0/docs/installation.md#comfyui-manager)

Verified the real Pony download and a 512×512 generation on the physical RTX 3070. The service listened on loopback, and the checkpoint appeared in ComfyUI's model list. The model tests covered LoRA routing, supplementary VAE selectors, download resume, bad checksums, and removal of credentials on CDN redirects. An isolated Mango session at 1280×720 and 100% imported the published SDXL VAE through the floating file picker.

The workspace check rendered and activated the AI destination in all six layouts plus Ink across Hyprland, Mango, Niri, and Umbriel. Pointer checks covered all themes in the isolated Mango, Niri, and Umbriel sessions and Pixel Quest on physical Hyprland. The existing two-output Umbriel shortcut suite also showed an extra numbered workspace in the unchanged baseline. Fresh Windows-hosted Weaselway and non-NVIDIA GPU setup remain open. Review captures are under `~/.cache/atlas-live-review/ai-workspace/`.

The installed [model downloader](../hypr/.config/hypr/scripts/atlas-comfy-models.py) independently downloaded EasyNegative from a `www.civitai.red` model page, a `civitai.red` direct download link, and a `civitai.com` model page. Each import produced the same SafeTensors file in `embeddings/` with the published SHA-256. Regression checks covered domain selection, API key retry, and removal of credentials on CDN redirects. The API key check used an HTTP fixture.

### ComfyUI Field Guide

The private Sites project holds the guide source and owner access. Start with plain-language explanations of the image pipeline and a model chooser organized by the result the reader wants. The guide compares bundled and separate model files, explains the Load CLIP and CLIP Text Encode connection, and shows when to use ControlNet, inpainting, upscaling, and a second sampler. Model reference cards connect the expected effects to ComfyUI loaders and Atlas folders.

Verified the downloadable Pony starter and redraw workflows by importing them in ComfyUI 0.48.0 and running them on the RTX 3070. The redraw comparison holds the source, prompt, seed, and other settings fixed while changing denoise from 0.30 to 0.75. The separate-loader diagram follows the installed Z-Image-Turbo template. Browser QA covered five widths from 320 to 1440 pixels, including the model chooser, all four diagram presets, prompt copying, and downloads. Review captures and execution records are under `~/.cache/atlas-live-review/ai-workspace/guide-site/`.

## December 11 session checkpoint

The working tree contains the recent work on top of `19f2d0e1` and earlier local changes. Inspect it before editing. The root and nearest child [DOX contracts](../AGENTS.md) are the active instructions. The private checkpoint under `~/.local/state/atlas-handoff/` records the base revision, working-tree changes, deletions, and review captures.

- **Settings.** The shared window opens at 1200×800 logical pixels when the display has room. Drag the divider to resize the sidebar. The width persists in `settings.sidebarWidth` and the content keeps a usable minimum. The Sections button fits the themed label or centers its icon on narrow pages. Physical Hyprland on DP-1 at 2560×1440 and 100% confirmed **Super+,**, both drag limits, reopening, section jumping, and 430×650 compact search. An isolated 1600×1050 Mango session covered all six styles and Paper’s bar-attached panel. Settings index passed 252 checks and Quickshell Doctor passed 62. [Settings contract](../quickshell/.config/quickshell/modules/settings/AGENTS.md)
- **Notifications.** The installed Codex config uses the stowed completion hook for new or restarted CLI processes. Quickshell takes the D-Bus name on demand and keeps unread inbox entries after popup expiry. Stable popup delegates, coalesced atomic history writes, and durable notification identity cover bursts and reloads. A local Codex CLI turn reached physical Hyprland, and ordinary notification delivery started Quickshell from a stopped state in 1.4 seconds. Isolated Mango covered all six styles, actions, replacements, expiration, gaming mode, Do Not Disturb, and reload. [Notification regression](../verify/notification-pipeline-test.sh)
- **Zen.** The shared stylesheet enables a themed Linux backdrop and lets transparent pages show through. The live profile keeps footers and disables forced and hover-to-reveal styling. Red/blue backdrop swaps covered native transparency on all four window managers in isolated sessions, with a separate physical Hyprland check. Stow provisions the flags, stylesheet link, and signed Zen Internet defaults on the first install. The clean-profile test exercised a normal launch and preservation on rerun. [Fresh Zen regression](../verify/zen-first-run-test.sh)
- **Terminals and appearance.** Foot is the default and Kitty remains selectable in Settings. Fastfetch uses text logos, and the shortcut catalogue opens in Quickshell. The [migration inventory](terminal-migration-plan.md) records the affected entry points. The [reliability audit](reliability-audit.md) records broader theming, publication, and hardware checks.

The recent first-run checks used a disposable home with Zen already installed. A full native install, live WSL2 and Windows viewer checks, and the physical compositor checks listed in the reliability audit remain open.

## December 13 interface sound packs

The user accepted the six desktop sound sets and four alternate Atlas profiles. Each maps 11 distinct cues. The audio check verified 550 within-pack comparisons, played all cues through isolated PipeWire, and exercised 33 freedesktop events through libcanberra. A live Pixel Quest notification also reached PipeWire on physical Hyprland. The Windows and macOS system sound links were installed on this desktop. [Sound design and credits](../quickshell/.config/quickshell/assets/sounds/SOURCES.md) · [Sound regression](../verify/sound-packs-test.py)

## December 13 Luciole icon packs

The user approved the revised Atlas, Home Computer, Pixel Quest, Windows, macOS, and Paper artwork. The theme engine publishes 38 distinct drawings and 95 lookup names per pack. Each pack uses its approved colors. The shared mode switches Paper to Ink in dark mode. All 266 drawings match the approved preview, including Ink. [Approved icon review](https://luciole-icon-redesign-review.nuttyspice512.chatgpt.site) · [Artwork and credits](../theme-engine/.config/theme-engine/file-icons/SOURCES.md)

The icon regression covered 16, 24, and 32 px in light and dark modes. Theme publication and parity passed. The Luciole browser and Open File chooser showed all six packs in isolated Mango at 1600×1000 and 100% and 125% scaling, with an additional Ink pass at 125%. Captures are under `~/.cache/atlas-live-review/luciole-approved/`. The first-run `catppuccin` seed in a disposable home installed all six packs and selected Atlas.

`theme-apply --current` installed all six packs on physical Hyprland with DP-1 at 2560×1440, 165 Hz, and 100% scaling. All 570 installed lookup files matched the dark-mode output. GSettings and the portal reported Pixel Quest as the active pack. The visual review used the isolated Mango session. [Icon regression](../verify/file-icon-packs-test.py)

## December 13 SDDM login themes

**Settings → Appearance → Login screen → Login theme** offers Atlas, Atlas with desktop wallpaper, System default, and 44 named Qylock greeters from revision `4bf1400a03836`. Selecting an entry starts one graphical administrator authorization and applies the theme. The helper fetches the selected theme with its bundled fonts and media on demand and publishes its files before changing the SDDM selection. Both osu! themes use the bundled login menu. Settings sidebar groups start open and save explicit toggles in `settings.foldedGroups`. [Pinned source and credits](https://github.com/Darkkal44/qylock/tree/4bf1400a0383695fb6d3e12b28c35f996a3db9a4)

Qt 6 SDDM test mode rendered Atlas and all 44 Qylock themes on isolated Mango at 1600×1000 and 100% scaling. Six representative themes including Atlas also rendered at 125%. On the isolated desktop, Settings search reached the picker, installed Clockwork · Orbital, showed the saved selection, and restored System default in a disposable SDDM configuration. The settings index passed 253 checks. The publication regression covered configuration precedence, offline reselection, restoration, and failure cleanup. Captures are under `~/.cache/atlas-live-review/qylock-sddm/`. A physical login with a new greeter remains open. [SDDM regression](../verify/sddm-themes-test.py)

The Appearance follow-up verified the new picker and sidebar at 1600×1000 and 100% scaling on isolated Mango. The authorization fixture exercised a successful Clockwork selection and a cancelled change through the same asset handoff, with no terminal window. The physical installation registered the root-owned publisher's polkit action. Captures are under `~/.cache/atlas-live-review/login-theme-refinement/`.

The login-theme authorization follow-up verified **Super+,**, click-away, and cancellation using a separate GTK authorization fixture on isolated Mango at 1600×1000 and 100% scaling. Settings unmapped during the prompt and returned to the same Appearance page after cancellation. The SDDM regression verifies that the helper signals authorization after preparing the assets. Captures are under `~/.cache/atlas-live-review/login-theme-focus/`.

Native SDDM now reads the session catalog installed by `system/install-sddm-sessions`. The customized UWSM entries appear once each as Hyprland, Mango, Niri, and Umbriel. Verified the installed configuration with Qt 6 SDDM test mode on isolated Mango at 1600×1000 and 100%. The Atlas dropdown listed all four names, and Pixel Cyberpunk cycled through the same four names. The physical SDDM service stayed active during publication. Captures are under `~/.cache/atlas-live-review/sddm-session-catalog/`.

## Shared theme, wallpaper, and output state

The user approved this batch on 2026-12-07. The committed theme snapshot carries light or dark mode, Settings and the launcher share the wallpaper catalog and apply path, and the bar gradient pauses under lock. The popout controller resets an attachment when its output disappears. The primary bar remounts and the open detail mixer transfers to a surviving output. Niri uses the shared compositor backoff.

Verified theme switches and wallpaper retry on physical Hyprland, output removal and gradient lock recovery in isolated Sway, and reconnects in nested Niri. Native multi-display unplug verification remains open. [Audit and capture locations](reliability-audit.md#shared-shell-state-follow-up)

## Pixel Quest refinement study

The user approved the handheld RPG refinement direction on 2026-12-06. [Private case study](https://pixel-quest-desktop-study.nuttyspice512.chatgpt.site). The source is in `docs/pixel-quest-study/`. **Current capture** shows the existing shell in an isolated Mango session. **Refined prototype** keeps its three stepped HUD sections, tiled bottom rail, and dialogue-style menus. It adds larger mixed-case Pixeloid Sans, fixed-width clock digits, dedicated status glyphs, and clearer workspace and menu selection.

The supplied backgrounds are the original 5120×2880 Arborealis Dusk and Daylight PNGs by chjones. They are credited in the study under CC BY-SA 4.0. [KDE community submission](https://discuss.kde.org/t/arborealis-wallpaper-submission/4145). Inspected desktop and narrow captures and tested all nine prototype surfaces from 320 to 1440 pixels. Checks included status icon fit, keyboard launcher navigation, the Ethernet toggle, volume and mute, the update badge, and the clock popout. Review captures are under `~/.cache/atlas-live-review/pixel-quest-refinement/`. Porting the approved visuals to Quickshell and verifying them in live sessions remain open.

## Atlas cursor and Settings preview

The user accepted the Facet, Comet and Pixel cursors and the **Settings → Input → Cursor** preview. The shared artwork and renderer live under `theme-engine/.config/theme-engine/cursor/`. The shared Settings controls live in `quickshell/.config/quickshell/modules/settings/pages/CursorControls.qml`. The pinned renderer packages and format checks are under `system/atlas-cursor/`. Verified named states on all four nested compositors, mixed scaling on Mango and the Settings preview on physical Hyprland. Fresh physical logins with the private renderers and live Windows viewer verification remain open. Recordings are under `~/.cache/atlas-live-review/cursor/`.

## Umbriel workspace order

The user accepted `8f939178`. Umbriel declares its six destinations in native display order in `umbriel/.config/umbriel/config.toml`. The bar and overview use `hypr/.config/hypr/scripts/umbriel-workspaces` to show **1, 2, 3, 4, 5, AI**. The session layout test checks the declarations and bindings. The planned shortcut regression will exercise the destinations with real key presses.

## Atlas performance handoff

The user closed performance work for now after `1de24d95`. In `quickshell/.config/quickshell/modules/dashboard/GradientBorder.qml`, hidden windows now stop rotating their borders. In matched one-minute 165 Hz nested Mango runs the idle Windows taskbar submitted 9,348 frames before the change and one afterward. Physical verification covered the animated inbox rim, dismissal and taskbar switching. The five-hour same-PID profile and follow-up samples are in `~/.local/state/atlas-memory/`. A full-day post-fix sample was not taken and further profiling is deferred.

## Atlas shortcuts, inbox undo and output recovery

The user approved the refinements in `92f6eb8b`. The shortcut picker reads the active session bindings through `hypr/.config/hypr/scripts/session-shortcuts.py`. The player and mixer expose output routing, and the inbox supports undo after dismissal. `quickshell/.config/quickshell/shell.qml` restores open shell surfaces when their output disappears. Physical Mango review captures are under `~/.cache/atlas-live-review/refinements/`. The full-day memory check remains open.

## Atlas player handoff, Settings search and panel placement

The user approved the improvements in `938e352c`. Under `quickshell/.config/quickshell/`, `modules/dashboard/MediaBackend.qml` keeps the last playing app selected on pause. On physical Mango, **Super+M** followed VLC through playing and paused states and returned to Zen when VLC closed. An isolated final-player exit cleared the artwork. VLC used dummy audio output.

`modules/settings/NavRail.qml` and `Settings.qml` restore the search query and highlighted row with **Alt+Left**. Verified on Mango at 1,277 and 640 pixels wide. `shell.qml` and `modules/Compositor.qml` route keyboard-opened panels and bar clicks to their respective outputs. Inspected launcher, inbox, audio and calendar captures on two nested outputs in Mango, Umbriel and Hyprland and one output in Niri. Niri cross-monitor routing and the full-day physical Mango memory measurement remain open.

## Atlas notification inbox

The user approved the completed inbox on 2026-12-03. The implementation is on main through `c533bc29`. The drawer and group rows live in `quickshell/.config/quickshell/modules/centre/`, and the bottom-bar bell lives in `modules/bar/AtlasDock.qml` under the same Quickshell package. **Super+N** opens the inbox in all three layouts. The macOS and Windows bells open the three most recent messages. Group headers dismiss all messages from one app. The drawer animates within a fixed layer surface to keep its bounds stable on Mango.

On the physical Mango desktop, inspected all three layouts, screenshot previews, group expansion, News, controls and both bottom-bar popovers. Verified action delivery to the sender, clearing one test group with other history preserved, opening full history, Escape and dismissal by clicking the desktop or an application. Motion lint and Quickshell doctor’s self-test passed. Other compositors and physical multi-output click-away await verification. The full-day memory baseline is saved at `~/.local/state/atlas-memory/20261203T141102+0200.json` for PID 97828. The greeter and inbox reviews kept that process running, including live QML reloads.

## Visual review and desktop audio

For every UI change, use the normal desktop entry point, capture the running implementation, and inspect the pixels before submitting it for acceptance. Record motion when timing or travel matters. Compare the rendered composition directly with any reference image or video the user supplied. The [desktop review](desktop-v3/dist/index.html#desktop-review) contains the revised Atlas captures.

On the physical desktop, an active Quickshell service kept showing its previous interface after a failed QML reload. Check the latest reload in `~/.cache/quickshell.log` for `Configuration Loaded` and open the changed surface in that same session. Moving the wallpaper toolbar button into `modules/launcher/WallpaperToolButton.qml` and registering it in the launcher’s `qmldir` resolved the `Tool is not a type` failure. Verified a service restart and a subsequent live reload, opened Settings and the wallpaper gallery with **Super+,** and **Super+W**, and inspected the player, mixer, dock and taskbar on DP-1 at 2560×1440.

On 2026-12-03 the user confirmed playback through the motherboard analog **Line Out**. The USB Logitech device is used as a microphone. Keep the existing input selection unless the user requests an input change. The Atlas filter was stopped and WirePlumber rediscovered the physical sound cards. All Zen streams were verified on the motherboard sink. Run audio tests with private PipeWire and Pulse sockets and WirePlumber hardware monitors disabled. A private session bus alone still allows ALSA device discovery.

## Atlas Shell on main

The 2026-12-03 desktop refinements are deployed on the native machine. **Linux** is the rails layout, macOS mounts only the bottom dock, and **Atlas** is the motion preset formerly named Serpantinum. The wallpaper gallery starts on the saved image and filters by theme. The refreshed profile image is the repo's `quickshell/.config/quickshell/assets/logo.png`, linked from `~/.face`. Liquid Glass also selects Hyprland's native acrylic blur for translucent windows. Verified that switching back restores Kawase blur and that the selection survives a compositor reload.

The physical installation now includes the Atlas SDDM theme, Mango, Umbriel, and their Atlas session entries alongside Hyprland and Niri. Inspected the installed greeter's session selector in SDDM test mode. Mango and Umbriel opened the shell in nested sessions. Fresh physical SDDM logins into those two sessions are still open for verification. A nested Atlas lock using the production lock components and `/etc/pam.d/passwd` accepted the user's real account password and released the lock. A separate test with disposable credentials verified rejection followed by successful retry. The native desktop stayed unlocked throughout.

The user approved the initial Atlas Shell window-material work on 2026-12-02. `main` is the release branch. `v2` archives the former desktop at `2171258b`. Blur and Liquid Glass apply to Settings, Appearance Atelier and Package Workbench. [Atlas user guide and measured results](../README.md#using-atlas-shell)

- The remaining case-study implementation adds wallpaper gallery/grid favorites, single-player video previews, a forecast orbit and per-output companion placement, taskbar and dock layouts, adaptive Settings navigation, anchored popout motion and notification history navigation. Desktop entry points include **Super+W**, **Super+D → Weather**, **Super+M** and **Super+, → Bar**. Existing rails remain the default. `modules/Compositor.qml` tracks alternate compositor workspaces. `shell.qml` owns output placement.
- Verified wallpaper cancellation and still application in nested Hyprland, and video application through a simulated software-rendered viewer profile. A 640-pixel Settings window reached Window manager through keyboard search. VLC playback exercised the actual player and EQ UI. The shared CAVA process appeared while playing and stopped after pause and its five-second grace period. Generated all three Niri motion profiles with the normal motion switch. The former Snap profile was replaced on 2026-12-03 by Serpantinum’s full workspace slide.
- The audible EQ uses `hypr/.config/hypr/scripts/atlas-eq` and the on-demand `atlas-equalizer.service`. The private PipeWire regression in `hypr/.config/hypr/scripts/tests/atlas-equalizer.sh` measured −12.00 dB in both channels at 1 kHz and confirmed Flat, switching outputs, bypass and the default sink.
- Native optional profiles live under `mango/` and `umbriel/`. Their installers are `./install.sh --mango` and `./install.sh --umbriel`. In two-output isolated sessions, tested launchers, Settings, per-output fullscreen suppression, notification delivery, workspace changes, capture through the desktop portal, and lock recovery after a forced shell restart. Native Arch and simulated WSL installer plans were checked. Physical SDDM logins into both experimental sessions, Windows-side presentation, and physical high-refresh and multi-display feel remain open.
- The opt-in SDDM theme lives under `system/usr/share/sddm/themes/atlas`. A disposable Arch VM ran the real appearance installer, exercised failed-password retry and a successful PAM login, then ran the restore path and displayed the previous greeter. The release checks include motion-lint, theme-parity, settings-index-check, both bar geometry suites and quickshell-doctor's self-test.

## Where changes belong

- GNU Stow packages live under each app directory, usually at `<package>/.config/<app>/`. Edit the repo sources. On this machine Hyprland, Quickshell and Fastfetch resolve back to them. Fish's plugin directories contain individual symlinks and host-local plugin files, so a new Fish function needs its own link or a restow.
- Hyprland uses `hypr/.config/hypr/hyprland.lua` and `config/*.lua`. Use the current Lua dispatchers via `hyprctl eval` for live tests. Some legacy dispatch commands used by older examples fail on this build.
- Quickshell's root is `quickshell/.config/quickshell/shell.qml`. Its user service is `quickshell.service`. The launcher, bar, settings and lock each have their own components and IPC handlers. Use `systemctl --user restart quickshell.service` when a restart is needed.
- Matugen templates live in `matugen/.config/matugen/templates/`. The theme engine generates and commits files under `~/.local/state/theme/`. Change the template or generator for durable fixes. To validate or deploy one template in isolation, stage a render with `theme_engine_generate` from `theme-engine/.config/theme-engine/lib/generate.sh` and inspect the staged file before installing it.
- `install.sh` and `stow.sh` are the shared onboarding entry points. The [installation guide](../README.md#installation) documents both launch paths.

## Native Arch Niri session

The user marked this task done on 2026-12-02. The desktop was back in Hyprland at handoff.

- `./install.sh --niri` adds the optional Niri session to an existing native Arch setup. The installed SDDM entry **Niri (dotfiles, UWSM)** runs `uwsm start -e -D niri -- niri --session`, which also works from a TTY. **Settings → Session → Switch compositor** opens the logout confirmation so the user can select a session at the next login. Hyprland remains the default installation and the only Arch WSL2 session. [Niri installation and shortcuts](../README.md#optional-niri-session)
- `niri/.config/niri/session-start` imports the live compositor environment for systemd and D-Bus without a second UWSM readiness notification. The supervised `niri-wallpaper.service` keeps the shared wallpaper running, and the theme engine writes `~/.local/state/theme/niri.kdl`. Rebuilt the physical desktop's Quickshell 0.3.2-1.1 against Qt 6.12.1 and verified its ABI. A fresh SDDM login brought up the shell, wallpaper and Niri's accessibility and screencast interfaces. The Acer display's 165 Hz mode is set in the host-local `~/.config/niri-local.kdl`.
- `niri/.config/niri/super-tap.py` uses Niri's accessibility keyboard monitor to open the main menu on a short **Super** tap. **Super+Shift+Space** also opens the main menu, **Super+Space** opens Apps, and **Super+Tab** opens Niri's overview. The user reported that **Super+Tab** worked. Tested the tap handler with either Super key, key chords and long holds.
- `niri/.config/niri/config.kdl` and Quickshell's `modules/WindowInset.qml` match the physical desktop's 20-logical-pixel Hyprland spacing. `modules/Compositor.qml` tracks Niri workspaces and tiled windows, fills the usable width when a workspace has a single tiled window, and clears app maximize requests that would span to the edges. On the physical desktop, Kitty and Zen each filled the 2520×1342 usable area on the 2560×1440 display. Nested checks covered Spotify, multiple scrolling columns, expansion after closing a neighboring window, and preservation of floating dialogs and fullscreen.
- Verified Niri 26.04 config validation, the SDDM entry, Quickshell's ABI and the WSL installer guard. Nested Niri checks covered the launcher, panels, notifications, theme reload and lock recovery after a shell restart. `theme-parity`, `motion-lint` and `quickshell-doctor --self-test` passed. `settings-index-check` still reports the pre-existing Network, Bluetooth and Display mismatches. Physical multi-display and fractional scaling, bare Super tap, password unlock and screencast capture remain open for verification.

## Thunar selection and theme carousel

The user marked both fixes done on 2026-12-02.

- `matugen/.config/matugen/templates/thunar.css` applies paired selection colors to file views in Thunar. `theme-engine/.config/theme-engine/lib/generate.sh` derives readable text colors for focused and unfocused selections. The native desktop has the updated Dracula stylesheet installed. Verified selected file and folder names in Icon, Compact, and Detailed views in nested Hyprland. The 44 focus and backdrop color pairs across 22 themes measured at least 4.59:1 contrast.
- **Super+T** and **Style → Theme** open the searchable carousel in `quickshell/.config/quickshell/modules/launcher/ThemeMode.qml`. It shares `PickerCarousel.qml` with the wallpaper picker. `theme-engine/.config/theme-engine/theme-preview` renders the catalog with the same palette derivation as `theme-apply`. Browsing previews colors across Quickshell through `modules/Colours.qml`. **Enter** applies the full desktop theme, and **Esc** restores the saved colors.
- Verified the carousel on the native shell and opened it through **Style → Theme** in nested Hyprland with software OpenGL. Verified live recoloring, search, Escape restoration, wallpaper filtering, and that Catppuccin Latte and Material You Light commit the previewed palettes in an isolated home. Dracula remains active on the physical desktop. `theme-parity`, `motion-lint`, and `quickshell-doctor --self-test` passed. Live Windows viewer verification remains open.

## Main bar shapes, dashboard, and menus

The user approved the shape study and marked the implementation done on 2026-12-02.
The user also marked the follow-up to match the Super menus done on 2026-12-02.

- **Settings → Bar → Bar shape** selects Pacman, Bevel, Notch, Orbit, Split, or Spine. Pacman is the default. `quickshell/.config/quickshell/modules/bar/BarStyle.qml` owns the choices and module glyphs. `WorkspaceMark.qml` renders each shape's workspace states, and `BarRoles.qml` gets the colors from the active Quickshell palette.
- `modules/Bar.qml` and `modules/EdgeBar.qml` keep Pacman's existing Continuous weld and give the other shapes a separate frame. `modules/bar/SectionPopout.qml` places and styles each design's cards. Split aligns to the owning shelf, and Spine joins the bar.
- **Super+D** opens `modules/Dashboard.qml`. The dashboard shares the popout fill, rim, and corner profiles through `BarRoles.qml`, `BarPlate.qml`, and `barshape.js`. Pacman keeps its gradient rim and rail flares where attached. Spine joins a visible horizontal bar when the dashboard fits along it and uses a closed top card with a vertical or hidden bar.
- Verified the bar and dashboard in all 60 shape, orientation, and rail combinations in nested Hyprland. Measured popout clearance and Continuous joins at 100% and 125%. Two simulated Weaselway outputs using software OpenGL mounted their own bars and popouts. Verified shape changes while the dashboard was open and recoloring of the open popouts and dashboard with generated Catppuccin Latte and Material You palettes.
- Moving the bar's inline plate mask to `modules/bar/BarPlateRegion.qml` restored hot reload when the live shell was stuck on Pacman. Verified Bevel and Split through the live Settings picker. The running shell loaded the dashboard update with Split active. The bar shape and edge-path tests, `motion-lint`, and `quickshell-doctor --self-test` passed. Visual verification of the dashboard on the physical desktop and verification through the Windows viewer remain open.
- `modules/launcher/Launcher.qml` styles the Super-tap menu, app launcher, and quick pickers. The shared frames also reach the audio, Wi-Fi, and Bluetooth panels through `modules/dashboard/PanelDialog.qml`, the notification center through `modules/centre/NotifCentre.qml`, the power actions through `modules/session/PowerMenu.qml`, and workspace tiles through `modules/overview/WorkspaceTile.qml`. `BarStyle.qml` shares rail clearance and Spine attachment rules across the top-opening menus. The launcher follows the bottom rail when rails are enabled.
- Verified the main menu and audio panel across all 60 shape, orientation, and rail combinations in nested Hyprland. Opened the other shortcut surfaces, switched the launcher shape and theme while it was open, and verified the notification illustration uses the active accent. At 125% on two simulated Weaselway outputs, verified launcher and panel placement on the main display and overview placement on the focused display with icon previews. The native service reloaded and opened the main menu and audio panel with Bevel selected. Bevel is active at handoff. Live Windows viewer verification remains open.

## Animation presets and app launch

The user marked this task done on 2026-12-02.

- **Settings → Window manager → Animation style** and the dashboard offer **Snap**, **Smooth**, and **Elastic**. The presets live in `theme-engine/.config/theme-engine/motion.json`. The theme engine renders the shared tokens and `hypr/.config/hypr/config/animations.lua` registers the selected Hyprland overrides. `hypr/.config/hypr/scripts/motion-switch.sh --list` lists the presets. It resolves saved `caelestia` and `zen` selections to Smooth. The Reduce motion setting was retired, and theme reload clears its old GTK and wallpaper overrides.
- Snap opens windows from 80% scale with a slight rebound over 175 ms, fades them in over 130 ms, and moves tiled windows over 160 ms. Workspace switches use short slides with crossfades. Smooth preserves the upstream Caelestia Hyprland animation configuration and maps the Caelestia Shell v2.5.0 motion tokens onto Quickshell. Elastic slides windows up from the bottom with a rebound and sweeps workspaces vertically. Snap is active on the physical desktop at handoff. [Caelestia Hyprland source](https://github.com/caelestia-dots/caelestia/blob/66125ba4c71072fe1a290f40c9656b7917b7a8c9/hypr/hyprland/animations.lua)
- `hypr/.config/hypr/scripts/app-launch` uses the warm UWSM app daemon for the main Hyprland app shortcuts, Quickshell's Apps list and pinned apps. It falls back to `uwsm app` if the daemon is unavailable. Verified that **Super+Return** and the Apps list open Kitty in its own systemd scope. In paired native launches, median time from launch to Kitty window mapping fell from 195 ms to 133 ms.
- On Hyprland 0.57.2, Smooth matched all 35 upstream animation records. In nested captures, Snap reached 98% of the final window width in a median 84 ms, down from 118 ms. The live Snap animation check passed, Hyprland reported no config errors, and `motion-lint` passed 837 checks. The broader equivalence check still reports the existing hardware-cursor baseline difference. Live WSL2 verification of the presets and faster app launch remains open.

## System checkpoints

The user marked this task done on 2026-12-02.

- `system/install-checkpoints` installs the root-owned helper from `system/usr/local/bin/arch-checkpoint`, the pacman pre-transaction hook, and the offline restore and cleanup units. The regular `install.sh` runs this setup before package changes. The hook stops a transaction if its checkpoint fails.
- **Settings → System checkpoints** creates manual checkpoints, adjusts retention, and queues or cancels a restore. Daily cleanup defaults to 30 days and preserves the baseline, newest checkpoint, and any queued checkpoint. Checkpoints cover system files, boot files and the pacman database. See [the recovery instructions](../README.md#system-checkpoints) for the exact scope and live USB or WSL2 recovery steps.
- The December 13 update follow-up matched four checkpoint records to one repository-and-AUR update. The hook now reuses the first usable checkpoint for each live `paru -Syu` run. A disposable tree verified reuse, independent runs, and replacement after an incomplete backup or changed mount layout. Real Paru invoked a fake pacman to confirm that each simulated phase inherited the same run identity. The updated helper was installed on the physical desktop. [Checkpoint regression](../verify/checkpoint-updates-test.py)
- The Package Workbench's **Update all** action opened a floating Foot or Kitty terminal above two existing windows on isolated Mango at 1600×1000 and 100% scaling. On nested Hyprland at the same display settings, the update launcher opened a 960×620 floating terminal and kept both tiled windows in place. Captures are under `~/.cache/atlas-live-review/package-update/`.
- On the physical Arch desktop, verified the installed helper and hook match the repo, the offline restore unit is enabled, and the cleanup timer is enabled and active. The catalog contains protected baseline `20261201T235506877002Z-baseline` with retention set to 30 days and no queued restore.
- Verified pre-transaction capture and a failed-hook abort in an isolated Arch root. A QEMU guest completed an offline restore across reboots with a separate `/boot`. The Settings page opened on the physical desktop. A restore on the physical desktop and a live WSL2 restore remain unverified.

## Dynamic cursors

The user marked this task done on 2026-11-28.

- The physical Arch desktop had a cursor plugin built for Hyprland 0.56.2 and was missing Arch's separate `hyprpm` package. Installed the package and rebuilt the plugin for Hyprland 0.57.2. The live compositor reported tilt mode enabled, shake-to-find disabled, and no config errors.
- `install.sh` includes `hyprpm` on native Arch and Arch WSL2. At compositor startup, `hypr/.config/hypr/scripts/theme-init.sh` starts `hyprpm-complete.sh` in the background. A matching build loads silently. When a rebuild is needed, Kitty opens for sudo authentication and the helper rebuilds, loads, and verifies the plugin. Failed builds retry at the next Hyprland login. Reconnecting the Weaselway viewer can reuse the running compositor.
- Verified loading from cache without sudo in a fresh nested Hyprland session and captured the cursor tilting during pointer movement. Simulated a stale build, first install, disabled plugin, older running compositor, and failed rebuild. The WSL2 installer plan includes `hyprpm`. A live rebuild and visual tilt check through the Windows viewer remain open.

## Native Arch and Arch WSL2 onboarding

The user marked this task done on 2026-11-25.

- Run `./install.sh --plan` to inspect platform and package selection without sudo. The default `./install.sh` detects the running environment, then `./stow.sh` links the shared configuration. Fastfetch, Gaming Mode and edge-bar improvements ship on both platforms.
- Native Arch selects Vulkan packages from PCI graphics devices and CPU microcode by vendor. It installs an LTS fallback kernel, integrates with an existing Limine installation, and selects the bundled VFIO hooks only for the original desktop's PCI layout and SDDM. Hyprland uses preferred display modes, automatic placement and scale, and saved per-output overrides from Settings. Native connectivity uses Linux providers.
- Arch WSL2 uses `wsl/install-stack` to reuse or provision Weaselway. A clean install uses the pinned v1.9.1 upstream Arch installer and needs a dxgdrm build for the running WSL2 kernel. The helper records package versions under `$XDG_STATE_HOME/weaselway/` (default `~/.local/state/weaselway/`) so it can restore patched packages after an Arch upgrade. The installer adds the custom Hyprland session command, the **Arch Linux (Hyprland)** Start menu shortcut, and the WSL Steam launcher. Touch forwarding remains available through `wsl/install-touch`.
- Stow seeds Catppuccin and the generated Fastfetch and Starship files for fresh profiles. Restow preserves the active theme, monitor overrides, and local VSCodium settings. It migrates older Stow links for VSCodium's settings and desktop-entry caches to user-owned files. `hypr/.config/hypr/scripts/theme-init.sh` applies the saved theme quietly at login.
- Verified package selection and installer command paths with simulated native Intel, AMD and NVIDIA hardware and WSL2. Verified both Hyprland config paths, the Windows connectivity probe in the live WSL session, and fresh Stow and restow in an isolated home. A physical native install and a clean Weaselway build remain open for end-to-end verification.

## Weaselway and display layout

- `wsl/custom-weaselway-session` is installed at `/usr/local/bin/custom-weaselway-session`. It selects the dxgdrm device and drops inherited and ambient capabilities before Hyprland starts. Those capabilities previously caused Bubblewrap failures in GTK image loaders. The Hyprland WSL overrides use `AQ_DRM_DEVICES=/dev/dri/by-path/platform-dxgdrm-card` as their guard.
- `fish/.config/fish/conf.d/weaselway.fish` opens the desktop for an interactive local WSL login. Set `ARCH_WSL_TERMINAL=1` for a terminal-only WSL session. The launcher is `wsl/launch-desktop` and its Windows helper is `wsl/windows-viewer.ps1`.
- Keep the viewer borderless at the native size of each selected monitor. The earlier exclusive fullscreen approach produced dark displays. `Ctrl+Alt+H` switches between Arch and Windows. The Windows Start menu contains **Arch Linux - Display settings**, also reachable from Quickshell under **Setup → Display**. It lets the user identify displays, assign them to Arch, and select the Linux main display.
- A cold WSL launch could outlast Windows window discovery and leave the viewer at 800×500. Single-display launches start at the selected display's dimensions when they fit within the initial RDP size limits. Larger modes resize after connection. `wsl/windows-viewer.ps1` gives discovery and placement separate timeouts. Startup failure cancels the pending viewer, releases the launcher locks, and records the error in the viewer log. A relaunch with a 13-second startup delay filled the 1920×1200 panel, and the user verified the fix.
- `wsl/weaselwayd-hyprland.conf` installs the `20-hyprland-socket.conf` drop-in. The daemon sees the live Hyprland Wayland socket through `$XDG_RUNTIME_DIR/weaselway-hyprland/wayland-hyprland`. This keeps WSLg from supplying the wrong pointer geometry. The drop-in keeps PipeWire on the normal user runtime socket. The viewer log is `$XDG_RUNTIME_DIR/arch-hyprland-viewer.log`.
- Cross-display dragging was tested. In multi-display mode the launcher disables SDL mouse auto-capture and keeps click-through on focus. The Windows helper delivers a missed left-button release to the originating viewer window when the drag ends on another display. Quickshell mounts a bar, workspace icons and rails on every assigned display. Notifications and default dialogs use the main display.

### Automatic Windows display detection

The user marked this task done on 2026-11-25.

- `wsl/launch-desktop` and `wsl/windows-viewer.ps1` follow the active Windows displays. The helper samples the physical display bounds, debounces changes, and fits each borderless viewer by its client area. The laptop viewer previously extended 11 pixels past each edge, clipping the Quickshell bar and rails.
- A move or rotation updates the existing viewer windows. A change in the assigned displays or their order reconnects the viewer to the running Hyprland session. A minimized viewer picks up changes when it returns.
- The live profile in `~/.config/weaselway/displays` is `auto`. It follows the Windows main display as `Virtual-1`. Display settings also supports a fixed assignment or an explicit Linux main display. Older multi-display lists follow new displays and retain their saved main display. Use `wsl/launch-desktop --list-monitors` to read Windows display names and bounds.
- Verified a live external portrait rotation, a switch to laptop-only, and the return to extended landscape through Windows while Hyprland stayed running. Both viewer client areas matched their Windows displays exactly. A physical cable unplug and replug was outside that verification.

### Per-display scaling

The user marked this task done on 2026-11-27.

- `wsl/windows-viewer.ps1` reads each display's pixel bounds, Windows scale, panel density and monitor identity. `wsl/display-layout.py` chooses an automatic scale and computes the logical positions. `wsl/launch-desktop` stores the Windows snapshot in `$XDG_RUNTIME_DIR/arch-hyprland-displays-windows` and writes the logical positions and scales to `$XDG_RUNTIME_DIR/arch-hyprland-displays`. `hypr/.config/hypr/config/monitors.lua` reads the latter and keeps the preferred DRM mode at the viewer's native pixel size.
- **Super+, → Display** in Quickshell offers **Automatic** and the manual scales supported at each output's resolution. `quickshell/.config/quickshell/modules/settings/pages/DisplayPage.qml` applies the choice through the launcher. Saved settings in `${XDG_CONFIG_HOME:-$HOME/.config}/weaselway/display-scales.json` follow the Windows monitor identity across output reordering. An unavailable saved scale falls back to automatic until the mode supports it again.
- The launcher verifies live Hyprland dimensions, positions and scales before saving an override. A failed layout is retried, then rolled back if needed. The Quickshell check compares the bar and rails' anchored spans before and after scaling, which catches stale widths even when they fit within the new output. If the shell fails to settle, the launcher queues a restart of `quickshell.service`.
- `modules/dashboard/ShellText.qml` uses Qt's curve renderer for bar, popout and Settings text when `QML_DISABLE_DISTANCEFIELD=1` is explicitly set. `modules/Bar.qml` and `modules/edgebarpath.js` draw the Continuous top bar and its right corner as one outline. Hyprland omits backdrop blur on the solid right rail. `modules/EdgeBar.qml` and `modules/dashboard/Design.qml` give the joined WSL frame four logical pixels of clearance at the right edge.
- `spotify/.config/spotify-flags.conf` is linked by `stow.sh` and makes the normal Spotify launcher use native Wayland. Verified Spotify switched from XWayland and received 120% on the external display. X11-only apps still use compositor scaling in WSL and can look soft above 100%.
- Live checks covered pointer alignment, Kitty moving between 150% on the laptop and 200% on the 4K screen, external rotation and a viewer reconnect. Verified the laptop bar through 100% → 125% → 150% → 100%, the Updates card, and the corner at 125% and 200%. On the later 1920×1080 external display, the pre-fix Windows capture showed the bar flush with the edge. The follow-up capture showed the full frame with clearance at 100%. Simulated failures exercised layout rollback, Quickshell restart and stale-width detection. The edge-bar path suite passed all 125 assertions.
- At handoff the laptop is `Virtual-1` at `0,1080`, 1920×1200 at manual 100%. The external monitor is `Virtual-2` at `12,0`, 1920×1080 at automatic 100%. Both services are active and Hyprland reports no config errors. Use `wsl/launch-desktop --list-monitors` for Windows bounds and DPI, and `wsl/launch-desktop --display-scales` for the active assignments and saved choices.

## Quickshell crash recovery

The user marked this task done on 2026-11-27.

- The installed Arch package `quickshell 0.3.2-1` was built against Qt 6.12.0. After the system upgraded to Qt 6.12.1, Quickshell reported an ABI mismatch at startup. Rebuilt Quickshell against the installed Qt using Arch's recipe and installed the local package as `0.3.2-1.1` on WSL. `qs --private-check-compat` passed on the staged and installed binaries. Recheck it after Qt upgrades. [Arch package recipe](https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell/-/raw/0.3.2-1/PKGBUILD)
- Quickshell crashed again at 09:00 with matching Qt versions and `GALLIUM_THREAD=0`. The report in `~/.cache/quickshell/crashes/gse7bf5pt/report.txt` shows Mesa's D3D12 driver segfaulting as Qt recreated its EGL context after device loss. Startup and crash output is in `~/.cache/quickshell.log`.
- `hypr/.config/hypr/scripts/quickshell-launch.sh` selects llvmpipe software OpenGL for Quickshell in Weaselway. Qt Quick keeps its shader effects and uses the normal text renderer. `quickshell/.config/quickshell/modules/GradientPhase.qml` samples the shared bar and rail gradient at 20 Hz in that mode, reducing idle CPU use with both bars visible from about 70% to 28% of one core.
- `quickshell/.config/quickshell/modules/AppLaunch.qml` restores the original graphics environment for apps and commands opened from Quickshell. A test app launched through the normal app picker reported D3D12 on Intel Arc 140V while the shell process loaded llvmpipe. Simulated launcher checks covered native Arch, WSL without Weaselway and both Weaselway detection paths.
- Verified both bars, three cycles of the Updates, Resources, Wi-Fi and Bluetooth popouts, Settings → Display, a live Overview thumbnail and the volume indicator. Over 11 minutes of live checks across two launches produced no new crash reports. The device-loss trigger, longer-term stability and the physical Arch desktop remain open for verification.

### Wallpaper picker crash

The user marked this task done on 2026-11-28.

- Opening the wallpaper picker created a Qt Multimedia player and triggered hardware decoder and encoder probes. The WSL Vulkan driver loaded D3D12 and aborted on a duplicate LLVM option registration. The stack is in `~/.cache/quickshell/crashes/18f1i1l5pt/report.txt`.
- `hypr/.config/hypr/scripts/quickshell-launch.sh` sets `QT_FFMPEG_DECODING_HW_DEVICE_TYPES` and `QT_FFMPEG_ENCODING_HW_DEVICE_TYPES` to `,` in Weaselway. Both lists must be empty because the multimedia backend probes both on startup. Wallpaper video previews use software decoding, and `quickshell/.config/quickshell/modules/AppLaunch.qml` restores the inherited values for launched apps. [Qt Multimedia hardware acceleration settings](https://doc.qt.io/qt-6/advanced-ffmpeg-configuration.html)
- Verified three opens through the **Super+W** launch path, **Style → Wallpaper**, and **Settings → Wallpaper** in the live WSL session. The shell stayed on the same PID with zero service restarts and no new crash reports. An isolated Quickshell instance played a sample MP4, and separate probes verified environment restoration and both Weaselway detection paths. The desktop had no live wallpapers in its library during the check. Live video tiles in the picker and the physical Arch desktop remain open for verification.

## Workspace Overview and Continuous bar

The user marked this task done on 2026-11-27.

- **Super+Tab** opens on the focused display. `quickshell/.config/quickshell/shell.qml` selects the output, and `modules/Overview.qml` fits all ten numbered tiles and the scratchpad within the layer surface's logical size. `modules/overview/WorkspaceTile.qml` uses the source monitor's logical dimensions to fit the window layout inside each tile.
- On WSL, a shared-memory window capture blocked Hyprland's IPC for 461 ms in a live trace. When `QUICKSHELL_SOFTWARE_RENDERING=1`, the Overview skips the row cascade and uses a static selection outline. `modules/overview/WindowThumbnail.qml` and `DragGhost.qml` show app icons and window titles in that mode. Native Arch retains live thumbnails and the original animations. `qs ipc call overview status` reports `previewMode=icons` while the WSL Overview is open.
- With tracing removed, the WSL Overview reported all tiles ready in 75–86 ms across three runs. The follow-up Hyprland IPC sample peaked at 5 ms during opening. Verified keyboard navigation and window activation with three open windows. A separate Quickshell probe loaded a thumbnail with capture enabled in WSL. The physical Arch desktop remains open for verification.
- In the horizontal Continuous frame, `modules/EdgeBar.qml` reserves the painted right rail and its inset. `hypr/.config/hypr/config/windowrules.lua` arranges the horizontal surfaces first so both meet the right rail. `modules/edgebarpath.js` draws the full bottom turn with the same 26-logical-pixel outer radius as the top turn. `modules/bar/ClockActionsCapsule.qml` aligns the pill with its centered trigger cell.
- Verified Overview fit and bar geometry on both WSL displays at 100% and on the laptop at 150%. Measured a 10-logical-pixel gap from the tiled window to each straight painted edge on the laptop. Verified the clock popout and that switching to the vertical bar and back restores the horizontal frame. Both displays are back at 100%. The edge-bar path suite passed 126 assertions, and `quickshell-doctor --self-test` passed 61 checks.

## Vertical Continuous bar and Security Center firewall

The user marked these tasks done on 2026-11-27.

- `quickshell/.config/quickshell/modules/Bar.qml` reserves the full painted slab in both Continuous orientations. The vertical bar now reserves 58 logical pixels including the 6-pixel edge margin, up from 50. The gradient period for the corner joins follows that reservation. `hypr/.config/hypr/scripts/quickshell-doctor` checks both painted rims on either axis.
- Verified both WSL outputs at 100% through a vertical → horizontal → vertical switch. A laptop screenshot showed a 10-logical-pixel gap from the tiled Kitty window to the painted bar and intact rail joins. The bar's hard-hide state released the right reservation, and restoring visibility recovered it on both outputs. The bar is vertical at handoff. The edge-bar path suite passed 126 assertions, and `quickshell-doctor --self-test` passed 62 checks. Vertical verification at fractional scales and on physical Arch remains open.
- In `quickshell/.config/quickshell/modules/security/SecurityBackend.qml`, the privileged action process drops the inherited `SHELL` variable. On this host `pkexec` rejected `/usr/sbin/fish` because `/etc/shells` lists the Fish binary via `/usr/bin/fish` and `/bin/fish`. The backend's `firewall-check` action reached the graphical polkit prompt after the fix. The installed `/etc/nftables.conf` passed validation and loaded in an isolated network namespace. The live Linux firewall is disabled. Completing an authenticated enable through **Settings → Security** remains unverified.
- Windows Hyper-V Firewall was already enabled by default for WSL. The effective policy blocks inbound by default, allows outbound and permits host loopback. The built-in inbound rules allow IPv4 ICMP types 3 and 11, IPv6 ICMP types 1, 3, 135 and 136, and multicast DNS on UDP 5353. WSL uses NAT, `.wslconfig` has no firewall override, and the Windows `portproxy` list was empty. [Microsoft's WSL firewall documentation](https://learn.microsoft.com/en-us/windows/wsl/networking#wsl-and-firewall)

## Fixes and verification

- **Touch input.** The stock viewer sent screen contacts and touchpad gestures through the same RDPEI channel, and the daemon treated them as touchpad input. The patches in `wsl/weaselway-viewer-touch.patch` and `wsl/weaselway-daemon-touch.patch` route native Windows touchscreen messages to direct Linux touch devices bound to the corresponding `Virtual-N` output. The synthetic touchpad path retains its own device. `wsl/install-touch` builds the pinned viewer and daemon from source and installs the pair under `~/.local/share/weaselway/touch/`. The daemon runs via `30-native-touch.conf`. The launcher prefers the patched viewer when the inherited setting points to the stock binary. The installer was exercised end to end. Injected taps and swipes worked on both displays without moving the mouse pointer, and a tap opened Quickshell's Updates card. The user then confirmed physical touchscreen and touchpad operation.
- **Kitty tiling.** Hyprland could transfer a maximized window's mode to the new terminal. `hypr/.config/hypr/config/windowrules.lua` gives ordinary Kitty windows an initial `fullscreen_state = "0 0"`. The standard `uwsm app -- kitty.desktop` launch was verified to tile beside an existing maximized window. Purpose-built Kitty surfaces use their own classes and rules.
- **Edge bar popouts.** `modules/Bar.qml`, `modules/bar/PopoutController.qml`, `PopoutTrigger.qml` and `SectionPopout.qml` own the geometry. The trigger selects the bar on its own output. Continuous bars expose the straight span where the complete popout, including both flares, can attach. Resources and Updates were verified to fit with the app drawer collapsed on the horizontal Continuous bar. Use actual layer geometry or a screenshot when checking another style or orientation.
- **Desktop lock recovery.** `modules/lock/Lock.qml` owns the session lock and unlock timer. It keeps lock state under the current Hyprland runtime directory and reattaches a PAM-backed lock client when a real output returns. WSL tests covered simulated output removal, DPMS off/on and recovery after forcing a Quickshell restart. The user confirmed recovery and password unlock on the physical desktop.
- **Themes, wallpaper and keybinds.** The user confirmed readable text and per-theme wallpaper changes. The wallpaper picker and theme engine accept Stow-linked images. **Style → Wallpaper** opens the same in-launcher carousel as the shortcut. Relevant files are the launcher components, `hypr/.config/hypr/config/keybinds.lua`, `scripts/wallpaper-{picker,switch}.sh` and `theme-engine/.config/theme-engine/lib/wallpaper.sh`. IPC shortcuts invoke explicit launcher routes so the menu stays in the intended mode.
- **Starship.** Fish reads the generated `~/.local/state/theme/starship-prompt.toml` unless `STARSHIP_CONFIG` is already set. `theme-engine/.config/theme-engine/lib/generate.sh` assembles it from the stowed base and the Matugen theme fragment. Change the base for prompt structure and the template for colors.
- **Fastfetch.** The old 54-column box overflowed on long values and was missing icons. The module labels and colors come from the Matugen `fastfetch.jsonc` template. `fastfetch/.config/fastfetch/render.py` sizes the box and logo for the viewport and preserves the logo picker and Kitty sprites. At smaller sizes it stacks the art or uses a compact logo and elides long values. Fish's `__fastfetch_setup_greeting.fish` makes the text greeting part of the first prompt so it can redraw on resize. The first command clears the greeting from scrollback and restores the ordinary Starship prompt. Running `fastfetch` in Fish uses the same layout. Commands with arguments pass through to the native binary. Verified all 14 spec icons in the active font, animated logo rendering, and a live 160 → 30 → 160 column resize with typed input preserved. The user confirmed the fix.
- **Steam and audio in WSL.** The user signed in and played Vampire Survivors. The old Steam launcher forced llvmpipe on games. `wsl/install-steam-launcher` lets 64-bit games use the GPU and 32-bit Steam use Mesa's software fallback, keeps `-cef-disable-gpu` for the web UI, and raises the Mesa shader-cache cap to 8 GB. Vampire Survivors reported D3D12 on Intel Arc 140V. The user confirmed sound after the muted `weaselway_rdp_sink` was unmuted. Hyprland's hardware cursor is enabled for Weaselway so Windows can move it independently of frames. Windows Best Performance is active. The laptop panel is 60 Hz, and WSL has all eight cores and about 15 GiB of memory.
- **Gaming performance verification.** With Quickshell Gaming Mode active, Vampire Survivors presented 900 frames in 15 seconds at fullscreen 1920×1200. XWayland Present events showed a 17.8 ms 95th-percentile interval and a 19.3 ms longest interval. Weaselway delivered about 300 frames per five seconds. Extra CPU weight gave no improvement in the short comparison. The transient `arch-wsl-vampire-gaming.service` restored the desktop settings after the test run and is inactive.
- **Steam close and Vampire Survivors input.** Super+Q requests a normal window close. A live keypress closed the Steam window while its web helper kept the same PID. `config/wsl-game-input.lua` forwards left clicks on release while Vampire Survivors is focused in Weaselway. Pointer drags no longer activate its on-screen movement stick, and a regular mouse click opened the game menu.
- **Wi-Fi and Bluetooth hover cards.** The user verified both cards. In Weaselway, `modules/bar/WindowsConnectivity.qml` runs `wsl/windows-connectivity.ps1` from the Quickshell service to read Windows radio state, the active Wi-Fi network, and paired Bluetooth devices. Each card uses that data when Linux lacks the corresponding device. The settings buttons hide the viewer and open the matching Windows Settings page. Both destinations were verified live. The Windows probe is disabled in native sessions.
- **Battery icon.** The user verified the color change. `modules/bar/MediaConnectivityCapsule.qml` uses `UPower.onBattery` and the display device's charge fraction. The glyph uses the theme accent on AC, the normal color above 30% on battery, the warning color from 16–30%, and the critical color at 15% or below. Charging was checked on the laptop, and the unplugged thresholds were checked with simulated battery levels.
- **Apps and hardware.** Kitty and VSCodium ran in Hyprland during integration. `wsl/browser-graphics-policy.json` contains the Firefox/Zen software-rendering and video-decoding workaround for Weaselway Mesa crashes. The full set of Quickshell surfaces and themes remains open for verification.

## Quick checks

Run these in Bash from WSL to select the live Hyprland instance and check the desktop.

```bash
export HYPRLAND_INSTANCE_SIGNATURE="$(hyprctl instances -j | jq -er '.[0].instance')"
export WAYLAND_DISPLAY="$(hyprctl instances -j | jq -er '.[0].wl_socket')"
hyprctl configerrors
hyprctl monitors -j
systemctl --user is-active weaselwayd.service quickshell.service
qs ipc --pid "$(systemctl --user show -p MainPID --value quickshell.service)" show
```

`hyprctl layers -j` gives layer-surface coordinates by output. Use the Quickshell `popout` IPC target with `open resources`, `open updates`, `open wifi`, or `open bluetooth` to verify a card, then call `close`. `upower -i /org/freedesktop/UPower/devices/DisplayDevice` shows the battery state and charge. Repo diagnostic entry points include `hypr/.config/hypr/scripts/keybind-doctor`, `quickshell-doctor` in the same directory, and `theme-engine/.config/theme-engine/theme-doctor`.

The user confirmed physical laptop touchscreen and touchpad input. The specific layout with the external display assigned as the Linux main display remains open in [WSL touch hardware verification](../.planning/todos/pending/2026-11-24-wsl-touch-hardware-verification.md).
