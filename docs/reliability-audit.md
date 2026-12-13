# Dotfiles reliability, appearance, and performance audit

December 7, 2026. The audit used the existing working tree, including the six desktop styles and Luciole integration. The physical session was Hyprland on DP-1 at 2560×1440, 165 Hz, and 100%. Isolated captures used Sway at 60 Hz with software OpenGL on the same Ryzen 5 5600X host.

## Findings register

| Severity | Finding and reproduction | Disposition |
| --- | --- | --- |
| High | A compositor reload failure rolled back the state directory but left the Luciole palette and file icons on the failed theme. Killing the apply after publication left no recovery record. | The publisher journals the generated state, Luciole outputs, app links, Kvantum and editor settings, and wallpaper selection. Recovery compares each attempted write with the published value and reports conflicts. The regression injects a reload failure and kills an apply at the reload boundary. |
| High | Stow moved a local `hyprland.conf` over an existing `hyprland.conf.bak`. Repeating the migration with two different file contents lost the earlier backup. | A second backup gets a unique filename. Two restows preserved both contents. |
| Medium | A folded Yazi directory put `theme.toml` inside the checkout, where it pointed at one user's state. Generated links could also overwrite local application configuration. | Yazi uses an unfolded Stow package and excludes the generated link. Restow repairs the host link. Theme publication preserves existing local application config files. |
| Medium | Paper displayed `Personalization` in EB Garamond in the sidebar and Liberation Sans in the page header. `Window material` used Liberation Sans alongside the serif section headings. Home Computer mixed Noto Sans into its CozetteVector headings. Launcher and lock requested a fixed FiraCode face in several places. | Shared controls now use the resolved body, heading, readout and icon roles. The launcher renders its menu icons separately from the text. |
| Medium | Home Computer's app font reached shell body text through the shared controls. A Settings-specific fix left that path active in other shell surfaces. | The committed profile now carries a shell body face alongside the app interface face. Shared labels, buttons, inputs and menus consume the shell roles directly. The Home Computer regression rejects its app face in rendered shell text and checks that Luciole still loads it. |
| Medium | In compact Settings, the search field could miss focus when **Ctrl+F** first opened the navigation pane. Opening Paper stock by keyboard placed its dropdown at the window's top-left. | Search takes focus once the pane is visible. Mouse and keyboard open the dropdown beside its control. |
| Medium | With a missing font, Qt, GTK and Kitty could make separate substitutions. In one isolated macOS apply with Inter absent, the previous desktop's Fontconfig override selected Pixeloid Sans. | Missing faces use explicit fallbacks. The committed profile records the requested and selected faces. GTK, Luciole, Fontconfig, Kitty and VSCodium use the profile. The installer includes `inter-font`. |
| Medium | Quickshell read appearance, palette and motion independently. A style switch could expose a mixture of old and new state. | Quickshell observes one atomically replaced snapshot, with compatibility reads for old state. App files publish under the same lock with per-file atomic replacement. Separate app readers can still observe different publication times. |
| Medium | The compliant Quickshell Doctor fixture contained the same 12-pixel reservation as its negative fixture. The self-test reported 61 passed and one failed. | The compliant fixture again uses a zero exclusive zone. The independent negative fixture still tests the reservation rule. The self-test reports 62 passed. |
| Medium | The first-time WSL path could provision Weaselway before the package upgrade and again afterward. | The pre-upgrade step records an existing stack's versions. Provisioning and repair run after package selection. Verified plan selection with simulated WSL detection. |
| Low | A disconnected Mango feed retried every second. Umbriel used the same fixed interval. | Retries back off to eight seconds and reset after a valid event. In a 19-second disconnect, the two Mango feeds made 36 attempts before the change and 10 afterward. Both subscribed when the endpoint returned. |
| Low | An unchanged palette still rendered 570 Luciole icon files. The profile attributed about 73 ms to the icon and palette render. | Icon rendering reuses a complete generation when the palette roles and artwork inputs match. Font, cursor and sound edits reuse the committed palette and motion files. |

## Verification

| Area | Evidence |
| --- | --- |
| Shell appearance | Opened Settings with **Super+,** before editing. Recorded the resolved settings fonts, then exercised all six styles with Settings open at 100% and 125%. Captured compact search, return to the highlighted search result, dropdowns, launcher, notification, audio and lock surfaces. Qt measurements came from `QFontInfo` on the running text items. |
| App integration | Compared GTK settings, Kitty, Fontconfig and VSCodium output with the profile. The Luciole checks use the browser, the real FileChooser portal and their font mappings. |
| Publication and Stow | Exercised render rejection, reload failure, interruption, preservation of a concurrent edit, missing fonts, all six desktop switch pairs, concurrent apply, fresh Stow and two restows. |
| Repository checks | Parsed 119 Bash, 39 Python, 9 XML and 7 Fish files. All four libvirt XML files validated. Mango, Umbriel and Niri config checks passed. The firewall passed kernel validation in a disposable network namespace. |
| Existing gates | Theme parity passed 2,241 checks. Motion lint passed 1,101. Settings index passed 235. Quickshell Doctor passed 62 self-tests. |
| Boot and recovery | A KVM Arch guest ran the real checkpoint installer with a separate `/boot`, queued a restore, booted into the offline restore target, and returned to the normal target with its original test file. |
| Native and WSL | Checked native and simulated WSL installer plans. The native core-install guest completed the official package transaction and entered AUR helper setup. Its full install remains open. Live WSL2 and Windows viewer checks need a Windows host with WSLg and dxg. |
| Physical deployment | Applied the saved Home Computer profile on Hyprland. Opened Settings, launcher and the audio mixer with **Super+,**, **Super+Space** and **Super+A**. Inspected captures on DP-1 and returned to the original workspace. |
| Physical typography | On DP-1, inspected both Settings panes, search results, the palette dropdown, the text editing menu, the app launcher, Program Cabinet, taskbar, calendar, dashboard, mixer, workspace switcher and inbox. The live check caught two Qt defaults in the calendar weekdays and text editing menu. Both now use the shell body face. Captures are under `shell-typography-physical/` in the audit directory. |

Run [the publication regression](../verify/theme-publication-test.sh) and [the live appearance regression](../verify/appearance-live-test.sh). The live test uses a private Wayland seat, D-Bus session, home directory and lock surface. Logs and captures from this audit are under `~/.cache/atlas-live-review/reliability-audit/`.

## Benchmarks

The desktop benchmark used software OpenGL at 1440×1000, 60 Hz and 100%. Open latency is the time from IPC invocation to the first nonempty buffer attachment, measured over 12 opens per surface and revision. Theme timings are medians of five paired headless applies. The shell-ready measurement is one process start per revision.

| Measurement | Before | After |
| --- | ---: | ---: |
| Warm Settings open | 169.6 ms | 133.8 ms |
| Warm main menu open | 82.5 ms | 70.8 ms |
| Same-palette apply | 1.037 s | 0.902 s |
| Sound preference change | 0.145 s | 0.341 s |
| Palette-changing apply | 1.084 s | 1.841 s |
| Idle CPU, percentage of one core | 18.94% | 19.16% |
| Idle buffer attachments per 10 seconds | 914 | 913 |
| Quickshell PSS after 12 menu and Settings cycles | 333.5 MiB | 343.3 MiB |
| Cold shell process to IPC ready | 1.72 s | 4.08 s |

Durable publication adds latency when hundreds of icon files change. The cache helps when they can be reused. The idle trace attributes redraws to the visible Atlas bar and rails. The single shell-ready sample is insufficient to establish a login trend. The short PSS sample is insufficient to establish a leak.

The matched workload opened wallpaper previews, notifications, overview and the media panel. Sway mounted the overview tiles without an Atlas workspace capture backend. Physical Home Computer mounted its overview, but the thumbnail counter stayed at zero. The isolated Mango runs stopped at EGL initialization. A separate isolated session captured VLC playing and paused. The private PipeWire regression measured −12.00 dB at 1 kHz and 0.00 dB in Flat mode, and verified bypass and device removal.

The 24-hour isolated soak runs as `atlas-reliability-soak.service`. It samples the shell PID, start tick, PSS, RSS, private dirty memory, CPU ticks and file descriptors every minute. It repeats the UI workload hourly and writes `soak.complete` after the final same-PID sample. The full-day result, full native install, live WSL2 install, Windows viewer and fresh physical compositor logins remain open.

## Shared shell state follow-up

- The dashboard reads the committed palette name and light or dark mode with its colors. On physical Hyprland, the open Atlas dashboard kept the same layer while switching from Catppuccin to Catppuccin Latte. The publication regression also checks that a partial font apply preserves the committed light mode.
- Settings and **Super+W** share the wallpaper catalog and apply process. In an isolated session, opening both views used one catalog invocation. A bad image left the picker open and the current wallpaper intact. A valid image closed the picker and updated the shared selection. Physical Hyprland captures cover the same rejection, retry, and Settings gallery. A separate fixture checked active video selection across theme folders.
- The gradient clock pauses when its surfaces are hidden or covered. In an isolated 1440×1000 Sway run with the Qt basic render loop and software OpenGL, the bar and rails submitted 1,094 buffers in six seconds before lock, zero under the lock, and 1,094 after unlock. With the desktop and renderer held fixed, pausing the visible gradient for six seconds reduced bar and rail submissions from 1,097 to three and Quickshell CPU from 35.5% to 0.5% of one core. The visible animation still runs in normal use.
- In a two-output Sway session, removing the clock popout's output cleared its attachment and remounted the primary bar. The clock reopened on the surviving output. Removing the output hosting the audio mixer moved the open mixer to the surviving output. Settings and the normal clock and mixer entry points were also checked on physical Hyprland, which had one active display.
- Niri now uses the shared compositor feed. A nested Niri session recovered its workspace overview twice after simulated subscription failures. Attempts followed the one, two, four and eight second backoff, then returned to one second after a successful connection.

Captures and traces are under `~/.cache/atlas-live-review/shared-shell/`.
