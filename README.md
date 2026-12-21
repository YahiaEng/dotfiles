# Atlas Shell · Desktop v3

Atlas Shell is a Quickshell desktop for Arch Linux and Arch WSL2. Each desktop theme remembers its color palette, wallpaper and appearance settings. Hyprland is the default compositor. Native Arch also supports Niri and offers experimental Mango and Umbriel sessions.

The latest Atlas Shell is on `main`. The `v2` branch archives the previous desktop. [Design study](.planning/research/desktop-v3-serpantinum.md) · [Interactive case study](docs/desktop-v3/dist/index.html)

[Rendered desktop screenshots and workspace recording](docs/desktop-v3/dist/index.html#desktop-review)

## Using Atlas Shell

| Open | What to try |
| --- | --- |
| **Super**, then type | Search applications, shell actions and Settings together. Try an app name, “wallpaper” or “interface volume”. Enter opens the selected result. Choose the Google row or press Ctrl+Enter to send the typed query to your default browser. Typing searches locally. |
| **Super+, → Input → Cursor** | Atlas offers Facet and Comet. Pixel Quest, Windows, macOS, Home Computer and Paper each supply their own cursor. Each follows the theme accent and comes in 24, 28, 32, 40, 48 and 64 logical pixels. Directional tilt and state animation can be switched independently. Move across the light and dark previews or select a shape to see its frames. |
| **Super+, → Audio → Interface sounds** | On Atlas, choose KDE Ocean, KDE Oxygen, Ubuntu Yaru, Kenney · Tactile or Kenney · Glass. Each maps a consistent recording to each action, including switching on and off, launching, placing, resizing, dismissing and undoing. [Recording credits and licenses](quickshell/.config/quickshell/assets/sounds/SOURCES.md). Choose a Preview action to audition a cue, or use Preview sound to replay it. Control and notification sounds have separate switches and a shared volume. |
| **Super+D → Quick Controls** | Use the tune button beside the tiles to add, remove or reorder tiles. The notification center shares this layout. The optional Audio output tile opens the mixer. |
| **Right-click the desktop → Edit desktop widgets** | Choose **Widgets** to add a focus timer, CPU and memory monitor, local-time skyline, pixel railway, or one of the existing widgets. The timer shares its session with the bar. A wider monitor shows recent CPU and memory usage. **Static artwork** freezes the animated scenes. Select a widget to reveal its handles, drag its face to move it, or drag an edge or corner to resize it. **Snap to grid** aligns the widget on release. Layouts are saved per display. |
| **Main menu → Learn → Keybinds** | Browse all configured shortcuts for the active compositor, search by action or chord, and press **Enter** to copy the selected shortcut. |
| **Super+T** | Browse six desktops with launcher and panel previews. Press **Enter** or select the button beside the preview name to switch. **Customize colors** opens the palette picker for your current desktop. |
| **Super+1–9 / Super+0** | Select a numbered workspace or the reserved AI workspace. Hold Shift to move the focused window (the focused column on Niri). Umbriel has six destinations per display, ordered **1, 2, 3, 4, 5, AI**. Both **Super+6** and **Super+0** select AI. On Hyprland, Niri and Mango the Linux bar shows 1–6 and AI, plus extra workspaces in use. |
| **Super+Tab on Hyprland** | Windows opens Task View with desktops along the bottom. macOS places Spaces along the top and labels each window underneath. Use the arrows and Enter to select, or **+** to create a desktop. Linux uses the full workspace grid. Mango, Niri and Umbriel list each workspace and its windows in the Atlas switcher. [Watch both layouts](docs/desktop-v3/dist/captures/desktop-layouts.mp4) |
| **Super+W** | The gallery opens on the active wallpaper. Browse with arrows, scroll or drag, or use **All themes** to select a collection. Each grid tile shows its theme. The swatches filter by image color. Switch to Grid, type to filter, and star a wallpaper to keep it in Favorites. A settled selection previews on the current output. Enter applies it and Escape cancels. The gallery plays the selected movie muted. Grid, static artwork mode and the Windows viewer use posters. |
| **Super+D → Weather** | Choose a day, then tap, swipe or use the arrows to bring an hour forward. Rotate starts the orbit. Pin adds a forecast to the current display. Position opens the desktop editor. Expand it for the next four hours and cache age. |
| **Super+M → Equalizer** | The route under the selectors shows where the selected stream is playing, including its active port when reported. **EQ active** appears when that stream goes through Atlas to a connected output. Select a stream and its output, then choose **Apply to stream** to enable the ten bands. Warm, Vocal and Bright apply curves to the selected stream. Flat resets its gains. Bypass returns the stream to its original device when available. When playback pauses, Atlas keeps the last playing app selected. If it closes, transport and artwork follow the remaining player. The Spectrum button switches between the strip and radial display. Software-rendered sessions sample 16 bands at 20 Hz while playing. |
| **Super → Style → Color palettes** | Browse palettes on the current desktop. Use the arrows to preview colors, Enter to apply the palette and its wallpaper, or Escape to cancel. |
| **Super+, → Appearance → Desktop theme** | Switch desktops or restore the appearance saved before entering Pixel Quest. Cursor size, pins, sound volume and mute stay with your account. |
| **Paper → Notes** | Open the current workspace’s notes from the top bar or desktop margin. Use **+** to add a note and **Pin to workspace** to leave it in the margin. **Settings → Appearance → Paper stock** switches between Paper and Ink. |
| **Super+, → Appearance** | Liquid Glass shows the live backdrop through translucent shell windows on acrylic-capable Hyprland. The floating dock and Settings sidebar have curved, pointer-lit edges. The sidebar, Appearance Atelier and Package Workbench use the wallpaper for refraction when the compositor cannot supply a live lens. Static artwork pauses ambient weather movement and uses still wallpaper previews. [Compare Blur and Liquid Glass](docs/desktop-v3/atlas-window-material.webp) |
| **Style → Desktop theme** | Atlas, Windows, macOS, Home Computer, Paper and Pixel Quest each apply their own motion. Color palettes keep the active desktop’s motion. |
| **Super+, then Ctrl+F** | Search Settings by feature or shortcut. Use the arrow keys and Enter to focus a matching control. Alt+Left returns to the same query and highlighted result. At narrow widths the destination button switches between the page and its navigation while retaining the current page. |

From the terminal, run `~/.config/theme-engine/theme-apply --desktop atlas`, replacing `atlas` with `pixel-quest`, `windows` or `macos` as needed. Use `theme-apply --palette dracula` or the existing positional `theme-apply dracula` to change colors.

Home Computer adds a raised bottom bar and a **Program Cabinet**. The bar shows workspaces with open windows and the current workspace, using the apps in each workspace for its title. **Super+Tab** opens a lightweight list of workspaces and windows, with arrow keys and **Enter** to select. Open the cabinet from the bottom bar or Super menu. **Work** and **Media** have their own pins. **Edit pins** changes the current workspace’s tools. The running row focuses open windows in that workspace. The desktop cabinet appears when the workspace is empty.

The Windows Start panel shares pins with the taskbar. The clock opens the calendar and notifications, and the tray opens Quick Settings. On macOS, the Dock and top menu bar open Spotlight and Control Center.

Each desktop supplies its own typography, prompt, interface sounds and cursor. Switch palettes under **Settings → Appearance** to recolor the current desktop. Paper and Ink share the same typography and controls.

Paper opens its menus and panels from their top-bar buttons. **Super+W** offers the artwork for the current Paper stock. [Wallpaper credits and licenses](wallpapers/Pictures/Wallpapers/Paper-credits.md)

| Desktop | Interface | Terminal and prompt | Default cursor |
| --- | --- | --- | --- |
| Atlas | Adwaita Sans | FiraCode Nerd Font Mono, segmented | Facet |
| Pixel Quest | Pixeloid Sans | Pixeloid Mono, stepped | Pixel |
| Windows | Carlito | CaskaydiaCove Nerd Font Mono, compact command strip | Windows |
| macOS | Inter | IBM Plex Mono, minimal | macOS |
| Home Computer | Cozette shell interface, Noto Sans app interface | Cozette Terminal, boxed | Home Computer |
| Paper | EB Garamond headings, Liberation Sans body | Liberation Mono, ruled | Nib |

The interface face is also the managed GTK and Qt default. Kitty updates its managed face in open windows, and Starship picks up the prompt on the next command. Fish honors an explicit `STARSHIP_CONFIG`. Atlas keeps a saved terminal face from the font picker, and app-specific font settings take precedence within their apps.

Choose **Foot** or **Kitty** under **Settings → Apps → Terminal**. Foot is the default for new launches. **Super+Return**, file-manager actions and interactive Atlas commands follow this choice. Newly opened Foot windows use the committed Atlas colors and terminal font. Fastfetch uses text artwork in both terminals. **Learn → Keybinds** opens the themed shortcut browser, where selecting a shortcut copies its chord.

Pixel Quest uses a three-part HUD and a tiled bottom rail with Apps and Dashboard. The shell and GTK use mixed-case Pixeloid Sans. Kitty, fixed-width readouts and the system monospace default use Pixeloid Mono. Kitty defaults to 13.5 pt for this desktop. Reopen applications that cache their font settings at startup. The status icons are vector outlines from the approved study, with Pixelarticons supplying additional shell symbols. [Pixeloid](https://ggbot.itch.io/pixeloid-font) · [Pixelarticons](https://github.com/halfmage/pixelarticons)

Pixel Quest opens Activity in a centered two-lane dashboard. Media, Performance and Weather offer compact views with a **Details** button for their full controls. Click the HUD’s Wi-Fi, Ethernet or audio status to open Quick Settings.

Fresh Pixel Quest profiles start with Arborealis Dusk. Arborealis Daylight is available in the wallpaper gallery. Both are the original 5120×2880 images by chjones from the KDE Plasma wallpaper competition, distributed under CC BY-SA 4.0. Existing wallpaper selections are preserved. [Arborealis source](https://discuss.kde.org/t/arborealis-wallpaper-submission/4145), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

VSCodium reads the workbench colors and the bundled Pixel Quest product icons. Relaunch Qt Widgets apps to load the Kvantum style and Zen to load its generated userChrome. Starship updates at the next prompt and Zellij watches its pane configuration.

**Super+E** opens Luciole on Hyprland, Mango, Umbriel and Niri. Luciole also handles folder links and Open and Save dialogs from apps that use the desktop portal, including **Wallpaper → Browse** and **Security → Scan target** in Atlas Settings. Existing Thunar installations and preferences remain available. You can change the folder association in **Settings → Apps → File manager**.

In Luciole, **Automatic** follows the Atlas palette while the file manager and chooser are open. Both also pick up the desktop style’s interface font and size. The **Atlas-Desktop** icon choice in Appearance Atelier follows the current desktop style and uses Papirus for icons outside the six Atlas file sets. [Luciole theming](https://docs.noctalia.dev/luciole/theming/)

### Native sessions and login

| Session | Installation | Verified scope |
| --- | --- | --- |
| Hyprland 0.57.2 | Default native Arch and Arch WSL2 desktop | Physical shell entry points and nested desktop interactions. Atlas keeps the viewer’s software-rendering path. |
| Niri 26.04 | `./install.sh --niri` | Native login from v2, plus nested Atlas picker, Settings, player, workspace reversal and lock. |
| Mango 0.19.11 | `./install.sh --mango` | Experimental native profile. Two-output layers, fullscreen isolation, tagged workspaces, notifications, lock recovery and a ScreenCast portal frame. |
| Umbriel 0.1.0, revision `a01c6b6d0366` | `./install.sh --umbriel` | Experimental native profile. Two-output layers, fullscreen isolation, workspace switching, notifications, lock recovery and a ScreenCast portal frame through the share picker. |

Install optional sessions after the shared desktop and Stow packages. Add `--plan` to see their dependencies. Umbriel uses the AUR packages `umbriel-git` and `xdg-desktop-portal-umbriel-git`. Select the corresponding Atlas session in SDDM. **Super+Shift+Space** opens the menu, **Super+Space** opens Apps, and **Super+Tab** opens Atlas on the focused display. Select a workspace with the arrows and Enter, press its number, or click a window to focus it. **Settings → Window manager** controls tiled-window spacing and borders separately for each installed session. Workspace and display controls use each compositor’s own facilities. WSL continues to use Hyprland.

UWSM waits for each compositor’s IPC socket and starts Atlas and its wallpaper service. Cold SDDM logins in a disposable Arch guest displayed the bar and saved wallpaper for all three sessions, including when each compositor’s startup script exited immediately. Run `hypr/.config/hypr/scripts/tests/atlas-session-layout.py` to check installation and native layout configuration. Its `--live` check compares the overview with the running compositor.

**Print** opens the capture panel. **Shift+Print** captures the focused window and **Ctrl+Print** captures its display. Choose **Copy**, **Save**, or **Annotate** after taking a screenshot. In Satty, **Enter** saves the annotated image to `~/Pictures/Screenshots/`. **Alt+Print** toggles Atlas recording. The stop button appears in the active bar layout and in the capture panel. Hyprland offers region and display selection when the recorder supports its outputs. Other backends use the ScreenCast portal picker. Recording preferences are in Settings → Session.

**Super+C** opens clipboard history. Select a row to preview it, then press **Enter** to copy the original bytes. **Pin** keeps a separate copy through history eviction. Image entries also offer **Open in Satty**. **Super+Shift+C** opens the confirmation for clearing history or clearing everything including pins.

Notification popups follow the active bar style. Hover to pause the timeout. Click the message to run the sender’s default action or expand a message that has none. The chevron opens the full text and actions. The close button clears the popup and keeps the message in the inbox.

In unified search, enter `focus 25m` and select **Start focus**. Click the countdown in the bar, dock, or taskbar to pause, resume, end the session, or silence notification popups. Manual Do Not Disturb is independent of focus.

In **Settings → Notifications → Calendar agenda**, enter a local `.ics` file or a directory containing calendars. Select a marked date in the dashboard, desktop widget, or taskbar calendar to read its events and join a meeting. Clear the path to disconnect the calendar. Existing installations can add the reader with `sudo pacman -S --needed python-recurring-ical-events`.

An active microphone, camera, or screen share adds a capture indicator to each bar layout. Click it to see the capture type, application, and device when the backend supplies them.

Run `hypr/.config/hypr/scripts/tests/atlas-shortcuts.py --captures /tmp/atlas-shortcut-review` from an installation with all four compositors to exercise the keyboard shortcuts in disposable sessions. Add `--session mango`, `--session umbriel`, `--session niri`, or `--session hyprland` to test one session. The test writes screenshots and compositor logs to the selected directory.

On Mango, release either **Super** key on its own to open the Atlas menu. **Super+N** opens notification history, **Super+A** opens the audio panel, and **Super+E** opens Files. Use **Super+arrow** to focus a tiled neighbor and **Super+Shift+arrow** to move the window. **Super+1–9** selects a tag and **Super+Shift+1–9** moves the focused window to it. Mango draws tiled windows without a colored border by default. Window and workspace motion follow the desktop theme.

On Umbriel, new scrolling columns open at the full workspace width inside the configured clearance. Run `umbriel outputs` to see the active refresh rate and supported modes. To save a mode for one monitor, put its `[output."Config name"]` section in `~/.config/umbriel-local.toml`, substituting the reported monitor identity, and set e.g. `mode = "2560x1440@164.999"`. Umbriel reloads the file when saved.

On native sessions, the launcher, inbox and audio panel follow the keyboard-focused output. Clicking a bar control opens its panel on that bar’s output. Passive notification banners and the Windows viewer keep their configured main display. If an output disconnects, the player and inbox remap on a surviving output. A mixed-scale Niri VM also verified that an expanded group and an open Settings search remain accessible after the change.

**Super+N** opens the same Atlas Inbox in Linux, macOS and Windows layouts. Each group previews the latest message, age and count. Expand it to read individual messages, see screenshot thumbnails and use actions supplied by the sending app. Use the dismiss button on a group header to remove all of that app’s notifications. The header contains Do Not Disturb and Clear all. After dismissing a group or clearing history, **Undo** is available for 6.5 seconds. It restores the history beneath newer arrivals. Actions remain available only for notifications whose sending app still has a live notification object tracked by Atlas. Clicking outside closes the inbox. The bottom navigation opens News and quick controls. Reopening the drawer returns to Inbox. The macOS dock and Windows taskbar bells show the three latest messages above the bar. Choose **Open full history** or press **Super+N** there to expand the drawer.

Choose a login theme under **Settings → Appearance → Login screen → Login theme** on native Arch. Selecting the theme opens the graphical administrator prompt and saves it after approval. Each Qylock theme downloads its bundled fonts, artwork, and videos from a pinned upstream revision on first use. Installed themes work offline. For fonts supplied separately, see the upstream requirements and place the specified file in the installed theme’s `font/` directory. [Qylock installation and credits](https://github.com/Darkkal44/qylock#readme)

Choose **Atlas with desktop wallpaper** to copy the current wallpaper and accent. **Atlas** uses the bundled greeter, and **System default** returns the selection to system configuration. Changes take effect the next time SDDM opens. The native installer provisions graphical authorization. On an existing installation, `system/install-atlas-greeter --setup-graphical` installs just that helper.

Every SDDM theme uses the same session list. Installed profiles appear as **Hyprland**, **Mango**, **Niri**, or **Umbriel** and start the corresponding customized session through UWSM. Native installation registers the sessions. Run `system/install-sddm-sessions` to apply the catalog on an existing installation.

### Performance checks

On the physical Mango desktop at 2560×1440 and 165 Hz, two six-second samples on an empty workspace with Linux rails visible measured Atlas at 32–33% of one CPU core before sampling the rail gradient, and 7–8% afterward. Mango fell from 41–45% to 12–17% across the same trials. The slow accent sweep samples at about 30 Hz on native hardware and 20 Hz with software rendering. Panel and workspace transitions retain their own animation clocks.

In a 60-second idle test with the Windows taskbar visible on a 165 Hz nested Mango output, Atlas submitted 9,348 taskbar frames while hidden panels continued to animate their borders. With border rotation gated on both item and window visibility, the taskbar submitted one frame. The native heap grew by 1.69 MiB in the original sample and fell by 0.18 MiB in the revised sample. Opening the inbox resumes its border animation.

After a fresh shell start, the test opened the player once and the still wallpaper gallery twice. Twelve seconds after closing them, Atlas used 594 MiB of proportional resident memory in the original run and 577–580 MiB in two optimized runs. These figures describe a short desktop workload. Video decoding and longer sessions can increase the working set. The gallery loads its video backend on the first settled video selection, and the notification surface unmaps after the last card exits.

A separate memory test on the same Mango desktop opened Wallpaper Settings, the gallery and a 1080p MP4 preview twice, then sampled Atlas after twelve seconds with the surfaces closed. Proportional resident memory fell from 535 MiB to 403–411 MiB at a fresh start and from 700 MiB to 490–492 MiB after the workload. The Quickshell launcher uses four jemalloc arenas and background page purging when the session has no explicit `MALLOC_CONF`. Wallpaper Settings shares cached thumbnails with the gallery and reads original stills as a fallback for visible tiles. During nine-second idle samples, the macOS dock and Windows taskbar made zero NVIDIA telemetry queries. Opening the Performance tab resumed polling.

Notification memory was measured by sending 1,200 notifications over a private session bus to an isolated Quickshell process running the Atlas notification service. The workload rotated individual dismissals, dismiss-all, opening history and enabling Do Not Disturb. After clearing history and waiting 20 more seconds, the old service still held 1,200 popup objects and used 149.0 MiB of proportional resident memory. The revised service held zero popup objects and used 127.2 MiB. Live actions follow the same 100-entry history limit, and closing a notification releases its popup even during a burst. These measurements cover the isolated process.

Before the full-width gallery redesign, the first wallpaper-picker open in nested Hyprland in a 100-entry library took 84 ms from the IPC request to a mapped layer. Across 30 warm opens, the median was 64 ms and p95 was 68 ms. The same v2 exercise measured 987 ms on its single cold open, then 63 ms median and 67 ms p95 warm. The libraries contained links to the same still. The probe includes IPC and layer polling. Latency through the Windows viewer remains unmeasured.

On the physical 2560×1440 Mango desktop, four warm runs used the 88-entry installed library, including one video and cached thumbnails. We sampled a 200×120-pixel region inside the selected still from **Super+W** and **Right** against its own settled frame. Median time to a recognizable current preview fell from 330 ms to 178 ms (mean RGB difference below 3/255). The final sharp frame arrived at 314 ms on open and 198 ms after Right, compared with 330 ms and 257 ms previously (difference below 0.1/255). These timings cover one still-to-still transition.

The current motion recording shows Atlas crossing between two populated workspaces and opening and closing Settings. A Qt frame-callback probe on physical Umbriel measured a 6.05 ms median and 6.28 ms p95 over 456 intervals at 2560×1440 and 164.999 Hz. Nested Mango and Niri checks used Super+Tab to open Atlas and switch workspaces. Each showed 20 logical pixels between the test terminal and the reserved rails. Fresh physical logins with the new startup configuration and fractional-scale Windows captures remain open.

The equalizer test runs on a private session bus with its own PipeWire server. It compares both channels of a 1 kHz tone, resets the filters, switches outputs, checks the original route after bypass and removes a routed output during playback. Run `hypr/.config/hypr/scripts/tests/atlas-equalizer.sh` to reproduce it.

## ✨ Features

- **Dynamic Material You theming** — colors auto-generated from your wallpaper via Matugen
- **20 static themes** include Catppuccin, Dracula, Rosé Pine, Gruvbox, Tokyo Night and Nord
- **Quickshell bar** — two orientations and six shapes under **Settings → Bar**, with workspace glyphs and popouts that follow the active theme
- **In-shell picker switching** — change themes and bar orientation on the fly, from the native QML launcher
- **Hardware-aware setup** — native GPU and display detection, plus Windows display and connectivity integration in Weaselway
- **Smooth animations** — Material Design 3 inspired bezier curves
- **GNU Stow managed** — clean symlink structure from `~/dotfiles` → `~/.config`
- **Modular Hyprland config** — separate files for monitors, keybinds, animations, window rules

## 📦 Stack

| Component       | Tool                  |
|:----------------|:----------------------|
| Window Manager  | Hyprland, Niri, Mango, Umbriel ([session details](#native-sessions-and-login)) |
| Status Bar      | Quickshell            |
| Launcher        | Quickshell (native QML) |
| Terminal        | Kitty                 |
| Prompt          | Starship              |
| Notifications   | Quickshell            |
| Wallpaper       | awww                  |
| Theming         | Matugen               |
| Lock Screen     | Quickshell (in-process) |
| Idle Daemon     | Hypridle              |
| Dotfile Manager | GNU Stow              |
| Font            | FiraCode Nerd Font    |

## 📂 Structure

```
~/dotfiles/
├── install.sh                          # Native Arch and Arch WSL2 installer
├── stow.sh                             # Symlink setup
├── wsl/                                # Weaselway onboarding and Windows helpers
├── .stow-local-ignore
│
├── hypr/.config/hypr/
│   ├── hyprland.lua                    # Main config
│   ├── config/                         # Monitors, keybinds, animations and window rules
│   ├── hypridle.conf
│   └── scripts/
│       ├── bar-orientation.sh          # Bar orientation switcher (invoked by the launcher's picker)
│       ├── wallpaper-switch.sh         # opens Settings ▸ Wallpaper (fzf TUI fallback)
│       ├── quickshell-launch.sh        # Guarded launcher for the QML shell root
│       ├── theme-init.sh               # Restores theme on login
│       └── screenshot.sh               # grim + slurp screenshots
│
├── quickshell/.config/quickshell/
│   ├── shell.qml                       # Shell root — bar, panels, overview
│   └── modules/
│       ├── bar/                        # Bar capsules (workspace, media, tray, clock)
│       ├── dashboard/                  # Super+D drawer panels
│       └── overview/                   # Super (tap) overview grid
│
├── kitty/.config/kitty/
│   ├── kitty.conf
│   └── colors.conf                     # Active colors (auto-managed)
│
├── matugen/.config/matugen/
│   ├── config.toml                     # Matugen settings + template registry
│   └── templates/                      # Matugen input templates (12 registered)
│       ├── hyprland-colors.lua
│       ├── kitty-colors.conf
│       ├── gtk-colors.css              # Shared by the gtk3 + gtk4 targets
│       ├── qml-palette.json            # Feeds the Quickshell bar's Colours.qml
│       └── ...                         # yazi, vscodium, fzf, zen, satty
│
├── theme-engine/.config/theme-engine/
│   ├── theme-apply                     # The switch entry point (static + dynamic)
│   ├── theme-doctor                    # Pipeline health gate
│   ├── theme-parity                    # Output-contract parity gate
│   ├── contract.json                   # Declared render targets
│   ├── motion.json                     # Shared motion tokens
│   └── palettes/                       # Static per-theme palettes (20 themes)
│
└── wallpapers/Pictures/Wallpapers/     # Your wallpaper collection
```

## 🚀 Installation

Start with an installed x86-64 Arch Linux system, a regular user with sudo, and internet access. Use the same checkout on either platform. The scripts detect the environment from the running kernel. They install packages and link configuration for the current user.

```bash
git clone https://github.com/YahiaEng/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --plan
./install.sh
./stow.sh
```

`--plan` shows the packages and platform-specific setup without making changes. Rerun the same install and Stow commands to update an existing checkout. Stow keeps your saved theme, monitor overrides, and local VSCodium settings. A fresh profile starts with Catppuccin. Add personal wallpapers under `~/Pictures/Wallpapers/` and use **Style → Wallpaper** to choose one.

The installer builds the pinned Atlas compositor with cursor and workspace effects. On native Arch, the SDDM entry uses that build when installed. The stock Hyprland recovery command from a TTY is `uwsm start -e -D Hyprland -- /usr/bin/Hyprland`. On WSL2 the session launcher selects the private Hyprland binary with the Weaselway display patch. Set `ATLAS_STOCK_COMPOSITOR=1` in the launcher environment to use stock Hyprland. Existing installations can build the renderer with `system/atlas-cursor/install hyprland` (or `niri`, `mango`, `umbriel`). Applications that supply their own cursor surfaces control their presentation. Relaunch applications that cache the old theme. The Atlas Hyprland renderer shows border resize hints at interior tile divisions and floating edges. Stock Hyprland limits compositor border hints to focused floating windows. Kitty shows the text pointer over the editable Codex prompt.

Stock Hyprland loads the dynamic cursors plugin at startup. After a Hyprland upgrade, the next compositor login automatically opens a Kitty window if the plugin needs rebuilding. Enter your sudo password when prompted. The helper rebuilds and loads the plugin, then closes the window. A current build loads silently. On WSL2, reconnecting the Windows viewer can reuse the running compositor, so this check runs when the Linux desktop session itself starts.

### System checkpoints

Open **Settings → System checkpoints** to save a manual checkpoint, change the retention period, or select a checkpoint and confirm a restore for the next boot. Use **Cancel scheduled restore** before restarting if you change your mind.

The installer creates a protected baseline. Pacman saves a checkpoint before changing installed packages and stops if checkpoint creation fails. The pacman transactions inside a single `paru -Syu` run share its first usable checkpoint. Separate package operations get their own checkpoints. Daily cleanup defaults to 30 days and preserves the baseline, the newest checkpoint, and any checkpoint queued for restore.

The first checkpoint copies the managed files to `/.arch-checkpoints`. Later checkpoints reuse unchanged files. A restore replaces system configuration, software, kernels and boot files, the installed pacman database, and DKMS state. Home directories and application data such as databases under `/var/lib` are outside the rollback scope. Checkpoints share the system disk, so recovery from disk failure requires a separate backup.

An existing installation can enable this feature with `./system/install-checkpoints`. On WSL2, systemd must be enabled. After scheduling a restore, terminate the distro from Windows with `wsl.exe --terminate archlinux` and launch it again. If the restore causes WSL to exit, launch the distro once more.

#### Recover when Arch cannot boot

Boot an Arch live USB. Mount the Arch root read-write at `/mnt` and mount the original boot and system partitions under it at the paths shown in `/mnt/etc/fstab`. For example, an EFI partition normally mounted on `/boot` goes at `/mnt/boot`. Run the helper with the recovery environment's Python and rsync.

```bash
sudo /usr/bin/python -I /mnt/usr/local/bin/arch-checkpoint status --root /mnt
sudo /usr/bin/python -I /mnt/usr/local/bin/arch-checkpoint recover CHECKPOINT_ID --root /mnt --confirm
```

Use the ID printed by the first command. The same commands work with a clean copy of `system/usr/local/bin/arch-checkpoint` if the installed helper is unavailable. When recovery succeeds, unmount the installation and boot it normally.

For WSL2, stop the broken distro and attach its VHDX with `wsl.exe --mount "<path-to-ext4.vhdx>" --vhd --bare` from an elevated PowerShell. Open a separate working WSL2 distro with Python and rsync, identify the attached disk with `lsblk -f`, and mount its Arch filesystem at `/mnt`. Run the recovery commands above, unmount the filesystem, then detach the VHDX before relaunching Arch. [Microsoft's WSL disk recovery instructions](https://learn.microsoft.com/en-us/windows/wsl/disk-space#how-to-repair-the-vhd-if-an-error-occurs)

### Native Arch

Keep your existing Arch bootloader and display manager. The installer selects Vulkan drivers from the detected PCI graphics devices, selects CPU microcode by vendor, and adds an LTS fallback kernel. It adds Limine integration for an existing Limine installation using its initramfs generator. The bundled single-GPU passthrough hooks target the original NVIDIA desktop's PCI layout and SDDM. The native shell uses NetworkManager, BlueZ and UPower for connectivity and battery status.

Reboot after installing or changing kernel drivers. Select **Hyprland** in the Atlas greeter (**Hyprland (uwsm-managed)** in the stock greeter) or run this from a TTY.

```bash
uwsm start hyprland-uwsm.desktop
```

Hyprland detects connected displays and chooses their preferred mode, placement and scale. Use **Setup → Display** to save per-output settings such as a higher refresh rate. If you manage boot entries manually, add the installed LTS kernel to your boot menu before relying on it for recovery.

#### Optional Niri session

After the shared desktop is set up on native Arch, run:

```bash
./install.sh --niri
```

Log out and select **Niri** in the Atlas greeter (**Niri (dotfiles, UWSM)** in the stock greeter). For a TTY login, run `uwsm start -e -D niri -- niri --session`. To switch back, open **Settings → Session → Switch compositor**, choose **Log Out** in the power menu, then select the managed Hyprland entry at login. Save your work before logging out. Arch WSL2 continues to use Hyprland.

Niri shares the Quickshell bar, launcher, theme, wallpaper, panels and lock screen. Tap **Super** or press **Super+Shift+Space** for the main menu. **Super+Space** opens Apps, **Super+Tab** opens the Atlas workspace switcher, and **Super+F1** shows its hotkeys. Niri’s numbered destinations and AI workspace have global names. Their shortcuts and bar buttons follow them across displays. Additional dynamic workspaces appear on their own display. A lone tiled window fills the usable workspace with the usual gaps. **Super+Shift+F** widens the focused column, and **Super+F** enters fullscreen.

Use **Settings → Display**, **Input**, or **Window manager** to open `~/.config/niri-local.kdl` for Niri-specific overrides. Niri applies valid edits live. The Niri profile locks after ten minutes of idle time and before sleep. Gaming Mode and the desktop recording toggle are available in Hyprland. Desktop themes apply their motion to Quickshell and the active compositor in all four sessions.

### Arch WSL2 with Weaselway

For a new instance, run `wsl --install -d archlinux` in Windows PowerShell. Follow Weaselway's Arch instructions to create a regular sudo user and install Git and Python. Use an x86-64 WSL2 instance with systemd, WSLg and Windows interop enabled, plus a Windows graphics driver that exposes `/dev/dxg`. The pinned Weaselway release needs a dxgdrm build for the kernel reported by `uname -r`. [Weaselway's Arch setup](https://github.com/weaselway/weaselway/blob/v1.9.1/distro/README.md) · [dxgdrm kernel builds](https://github.com/weaselway/dxgdrm/releases/tag/v1.4.0)

Run the same install and Stow commands above from a local Windows terminal opened into the distro as your regular user. The installer reuses an existing Weaselway stack or builds it using the pinned upstream Arch installer. It installs this repo's Hyprland session command, Windows Start menu shortcuts and Steam launcher. It can rebuild Weaselway's patched packages when an Arch upgrade replaces them.

After first installing Weaselway, run `wsl --shutdown` from Windows PowerShell so the driver and user groups take effect. Then open **Arch Linux (Hyprland)** from the Windows Start menu or run the command below from a local WSL terminal.

```bash
~/dotfiles/wsl/launch-desktop
```

With Fish as the WSL login shell, opening Arch starts Hyprland on the connected displays. By default, Arch uses up to four active Windows displays and follows the Windows main display. Each display gets one borderless viewer at its current Windows resolution. For a terminal-only session, run `wsl.exe -d archlinux -- env ARCH_WSL_TERMINAL=1 fish -l` from Windows.

| Action | Shortcut |
| --- | --- |
| Switch between Windows and Arch | **Ctrl + Alt + H**, or **System → Show Windows** in the Arch launcher |
| Choose the Linux main display | **Arch Linux - Display settings** in Start, or **Setup → Display** in the Arch launcher |
| Use Arch across both displays | **Arch Linux - Both displays** in Start |
| Use Arch on one display and Windows on the other | **Arch Linux - Primary display** or **Arch Linux - External display** in Start |

In Display settings, **Automatically use connected displays** follows the active Windows displays as they change. Turn it off to choose a fixed set. Choose the **Linux main display** to control where notifications and default dialogs open. **Identify displays** briefly numbers the physical monitors. Every assigned display gets its own bar, workspace icons, and edge rails.

Moving or rotating a display in Windows updates its position and size in Arch. Adding or removing a display briefly reconnects the viewer to the running Hyprland session. If Arch is minimized, it applies display changes when you bring it back. Use **Super + left drag** to move a window, or **Super + Shift + arrow** to move it in a direction.

Arch scales each display automatically using its resolution, physical pixel density when available, and Windows scale setting. The viewer stays at the display's native pixel size. In **Settings → Display**, choose a fixed scale for each display or select **Automatic**. Arch applies the scale live and saves it for that Windows monitor once Hyprland confirms the layout. Quickshell restarts if its bar surfaces fail to settle.

From a terminal, use `wsl/launch-desktop --list-monitors` to find Windows display names. Pass an ordered list such as `wsl/launch-desktop --monitors DISPLAY2,DISPLAY1` with the main display first. Use `wsl/launch-desktop --disconnect` from a WSL terminal to disconnect the viewer. [Weaselway display architecture](https://github.com/weaselway/weaselway/blob/main/ARCHITECTURE.md)

If Windows handles the Super shortcuts, focus the viewer and press **Right Ctrl + Right Shift + G** to toggle keyboard capture. Press **Right Ctrl + Right Shift + M** to return to Windows from the Linux lock screen, or **Right Ctrl + Right Shift + H** for the viewer's shortcuts. [Weaselway viewer input handling](https://github.com/weaselway/freerdp/blob/v1.3.0/client/SDL/SDL3/sdl_input.cpp)

On x86-64 Arch WSL, install Ninja with `sudo pacman -S --needed ninja` if needed, then run `./wsl/install-touch` to build the Weaselway viewer and daemon with native touchscreen forwarding, cursor caching and Windows audio output switching. For existing Atlas WSL installs, run `./system/atlas-cursor/install hyprland` to install the matching cursor hotspot support. Restart the Linux desktop after saving your work to load the new compositor libraries. The build uses the Arch development headers, CMake and Ninja. It disconnects the viewer after both builds succeed. Reopen Arch Linux from Start to use the touchscreen.

Open Steam from the application menu. To refresh just the WSL Steam launcher on an existing install, run `./wsl/install-steam-launcher`. The launcher lets Mesa select GPU acceleration for 64-bit games and keeps Steam's web interface on its software path. Games launched this way get an 8 GB Mesa shader-cache limit. Hyprland also uses Weaselway's hardware cursor plane so Windows can move the pointer between streamed frames.

If Firefox or Zen crashes with the Weaselway Mesa driver, merge the WSL browser policy into the browser's existing enterprise policies to use software WebRender and video decoding. [WSL browser policy](wsl/browser-graphics-policy.json)

The Wi-Fi and Bluetooth hover cards read Windows state when the corresponding Linux device is absent. Their settings buttons open the matching Windows Settings page.

The virtual displays default to 1× scale. The idle lock stays enabled while Windows handles display power and sleep. On an existing install, back up `~/.local/state/hypr/idle-overrides.conf` and reapply your idle settings from the Shell behaviour page to update the generated listeners. Run `ww-start-session stop` from the WSL terminal to end the session.

## ⌨️ Keybindings

| Binding              | Action                    |
|:---------------------|:--------------------------|
| `Super + Return`     | Open terminal (Foot by default) |
| `Super` (tap)        | Open Start in the Windows layout or the shell menu in Linux and macOS layouts |
| `Super + Q`          | Close window              |
| `Super + F`          | Toggle fullscreen         |
| `Super + V`          | Toggle floating           |
| `Super + L`          | Lock screen               |
| `Super + N`          | Toggle notification center|
| `Super + T`          | **Theme switcher**        |
| `Super + B`          | **Bar orientation switcher**|
| `Super + W`          | **Wallpaper picker**      |
| `Super + C`          | Clipboard history         |
| `Print`              | Screenshot (area select)  |
| `Shift + Print`      | Screenshot (window)       |
| `Ctrl + Print`       | Screenshot (full)         |
| `Super + 1-0`        | Switch workspace 1-10     |
| `Super + Shift + 1-0`| Move window to workspace  |

## 🎨 Theme System

**Static themes** copy pre-defined color files to each app's config directory. **Material You** runs `matugen` against the current wallpaper to generate a fresh palette.

All themes produce the same set of color variables (primary, surface, etc.) so every app stays consistent. The `theme-init.sh` script remembers your last choice and reapplies it on login.

### Adding a new static theme

1. Create `~/.config/themes/static/mytheme.conf` (Hyprland `$variable = rgba(...)` format)
2. Create `~/.config/themes/css/mytheme.css` (`@define-color variable #hex;` format)
3. Create `~/.config/themes/kitty/mytheme.conf` (kitty color format)
4. No menu entry to add — the launcher's Style ▸ Theme picker auto-discovers
   every `theme-engine/palettes/*.json` file on open

## 📄 License

MIT — do whatever you want with it.
