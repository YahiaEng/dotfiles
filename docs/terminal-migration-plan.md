# Atlas terminal migration plan

Approved with revisions · 2026-12-10

Use **Settings → Apps → Terminal** to choose Kitty or Foot. The preference applies to new launches that ask Atlas for a terminal. Both apps can run side by side. Use Foot when the preference is unset. Keep an explicit Kitty selection and show both apps in Settings.

This inventory covers the working tree for native Hyprland, Mango, Niri and Umbriel and Arch WSL2 using Weaselway. It identifies the active entry points, the state they read, and the work needed before offering Foot as a system-wide Atlas option.

## 1. Migration inventory

### Selection, default launching and interactive commands

| Surface | Current behavior | Migration |
|---|---|---|
| **Settings → Apps → Terminal** | AppsPage derives choices from desktop-entry categories and saves an executable in the existing apps.terminal preference. Foot ships Foot, Foot Client and Foot Server entries. All three advertise TerminalEmulator, and Foot and Foot Server share the same executable token. | Expose Kitty and standalone Foot deliberately and show availability. Preserve a previously saved custom terminal as a compatibility choice. Keep this preference as the only owner. |
| **Preference file** | Prefs.qml writes the file under HOME/.local/state/quickshell. The installed terminal wrapper reads relative to XDG_STATE_HOME when set. That can make Settings and the next launch disagree. | Make the path written by Prefs authoritative. Preserve a legacy XDG-only preference when the canonical file is absent. Cover malformed, missing, legacy and unavailable selections. |
| **Super+Return including WSL** | Hyprland uses the warm app-launch helper with kitty.desktop. Mango, Niri and Umbriel invoke UWSM with kitty.desktop directly. The Weaselway session runs the Hyprland binding. | Route all four through the selected terminal. Keep per-app scopes, compositor focus and the warm launcher. |
| **Application list, dock and Home Computer** | Explicit Kitty app entries launch Kitty. DockApps suggests Kitty before other terminals, WorkspaceCapsule assigns its terminal glyph, and Home Computer's terminal alias list tries Kitty before Foot. | Make generic Terminal actions and automatic suggestions follow the preference. Explicit Kitty and Foot app entries and user pins still launch the chosen app. Give both real app IDs the terminal glyph. Verify focus, running-app grouping, pins and hidden entries. |
| **Thunar → Open Terminal Here** | uca.xml passes the selected directory directly to Kitty. | Use the selected terminal with a working-directory argument. Test paths with spaces, quotes and Unicode. Preserve selection behavior. |
| **Open Yazi through Hyprland or Thunar** | Both explicitly launch Kitty with the yazi-fm app ID for the floating window rule. Yazi's Ctrl+T also launches Kitty directly. | Route Yazi through the selected terminal while preserving its app ID, title and floating geometry. Route Ctrl+T through the same launcher with Yazi's current directory. Verify image previews. |
| **Neovim and Yazi file associations** | nvim-terminal.desktop and yazi-terminal.desktop invoke /usr/local/bin/open-in-terminal and carry %F and %f. They deliberately advertise Terminal=false so the generic XDG opener invokes the executable. | Keep desktop IDs, MIME associations and the existing command-only interface. Use the same terminal resolver for these wrappers. Preserve multi-file versus single-file arguments and normal placement. |
| **Package Workbench and bar updates** | PackagesBackend and SystemCapsule directly build the configured executable plus -e. Workbench labels show the stored executable. | Route upgrade, install, remove, mark-explicit and bar update through the adapter. Keep literal argv, existing confirmation and package validation, and a detached interactive paru process. Display the effective terminal name. |
| **Appearance Atelier package and cleanup actions** | AppearanceBackend directly opens the selected terminal for catalogue installation and confirmed removals. It also parses kitty-font.conf for the displayed active font. | Use the launcher for interactive transactions and the committed profile to display the font. Keep current authorization, confirmation and process lifetime. |
| **Session & power and compositor editors** | The idle editor has a Kitty-only title, class, size and opacity branch. External compositor pages open Neovim in Kitty. The SDDM appearance installer launches Kitty with hold enabled. | Preserve all config paths, editor selection, title, working directory, TTY and hold through the adapter. Keep late-running installers and editors detached from the Settings page. |
| **Hyprland dynamic cursor recovery** | hyprpm-complete.sh opens Kitty at login when an interactive rebuild needs a controlling TTY for sudo. It also runs under Weaselway. | Resolve a usable terminal without Quickshell. Preserve login/rebuild locks, retry and unattended paths. Keep a launch-level Kitty recovery route if Foot is unavailable before the child starts. |
| **Claude Code, local models and AI Workspace** | MenuTree and ai-workspace.sh launch Claude Code in Kitty. ai-local-models.sh launches aichat in Kitty. Hyprland uses the ai-claude-code and ai-local-models IDs to route to workspace 10. | Use the selected terminal for both TUI apps. Preserve their preflight checks, app IDs, titles and routing. Browser-based AI tools already use their own launch path. |

Source files. [Apps Settings](../quickshell/.config/quickshell/modules/settings/pages/AppsPage.qml) · [Prefs](../quickshell/.config/quickshell/modules/Prefs.qml) · [Terminal wrapper](../system/usr/local/bin/open-in-terminal) · [UWSM helper](../hypr/.config/hypr/scripts/app-launch) · [Hyprland](../hypr/.config/hypr/config/keybinds.lua) · [Mango](../mango/.config/mango/config.conf) · [Niri](../niri/.config/niri/config.kdl) · [Umbriel](../umbriel/.config/umbriel/config.toml) · [Thunar](../thunar/.config/Thunar/uca.xml) · [Yazi](../yazi/.config/yazi/keymap.toml) · [Package actions](../quickshell/.config/quickshell/modules/packages/PackagesBackend.qml) · [Appearance actions](../quickshell/.config/quickshell/modules/appearance/AppearanceBackend.qml) · [Session actions](../quickshell/.config/quickshell/modules/settings/pages/SessionPage.qml) · [Cursor repair](../hypr/.config/hypr/scripts/hyprpm-complete.sh)

### Desktop utilities, images and editor integration

| Surface | Current behavior | Migration |
|---|---|---|
| **Wallpaper gallery and Super+W** | Quickshell already renders the wallpaper gallery and carousel. If IPC is unavailable, wallpaper-switch.sh opens a Kitty/fzf picker. The terminal picker also provides a shared apply entry point and extracts frames from video wallpaper. | Keep the native gallery as the ordinary path and keep an independent terminal fallback. Decouple preview rendering from apply/retry. Use Kitty graphics, Foot-compatible static preview, or block art according to the receiving terminal. The current Chafa branch can emit Kitty bytes in Foot because it checks Chafa's capabilities alone. |
| **Fastfetch logo picker** | Super+Shift+T opens Kitty/fzf. The Fish fastfetch-logo command runs the picker in its current terminal. Appearance Settings already calls its catalogue and apply operations. | Open the Quickshell text-logo picker from the desktop shortcut. Share the text catalogue and selection with Appearance Settings and the CLI. |
| **Fastfetch greeting and manual Fastfetch** | Fish and render.py check KITTY_WINDOW_ID and kitten before choosing animated images. The greeting has different output and resize handling for text art and inline graphics. | Use themed text art in both terminals. Convert saved sprite names to the Arch text fallback. Keep random, none, manual invocation and generated colors. |
| **Shortcut browser → View all** | The native launcher shows the active shortcut list. View all hands off to a themed Kitty window and a text table. | Extend the existing native browser to show the full grouped catalogue. Preserve the printable table and shell-independent fallback in either terminal. Use the active compositor's shortcut provider. |
| **Network** | Atlas Settings owns normal networking and access to the system connection editor. The retained nmtui-launch.sh utility opens Kitty. | Keep the desktop entry on native Network Settings. Route nmtui through the shared launcher as a real TUI and retain it for shell recovery. |
| **Font and icon pickers** | Script headers describe old Kitty-based pickers. Current desktop paths already use the native Appearance tools. | Keep those native surfaces. Move the active-font read and actual package operations described above. |
| **Paper syntax colors in Codex** | The Fish wrapper checks KITTY_WINDOW_ID before selecting the custom Paper syntax theme. Explicit user and project theme preferences take precedence. | Make the Paper default depend on the palette and a real interactive TTY. Preserve explicit preferences. This moves away from Kitty independently of Foot. |
| **Codex composer pointer** | Kitty's Python watcher inspects Kitty's screen cells, foreground PTY, caret and mouse to show an I-beam over the composer. | Keep the watcher on Kitty. Foot uses its existing pointer behavior. Exact parity would need the application to provide a cursor hint and verified support from Foot. Keep this separate from the Paper color fix. |
| **Fish on WSL** | weaselway.fish checks the Hyprland signature and KITTY_WINDOW_ID to avoid launching a new desktop from an existing graphical terminal. SSH and ARCH_WSL_TERMINAL also affect this path. | Recognize either Atlas graphical terminal plus a running Atlas compositor. Preserve cold startup from Windows Terminal, SSH behavior and the terminal-only opt-out. A WSLg Wayland variable alone cannot identify the Weaselway session. |
| **Shell, editors and multiplexers** | Fish, Starship, Neovim, Zellij and Yazi own their runtime. Their dependency is the launch, palette and graphics integration. | Preserve their normal commands and startup. Document using the existing Zellij configuration or compositor tiling for Foot tabs and splits when desired. Keep Kitty's native tabs and spaces available directly. |

Source files. [Wallpaper fallback](../hypr/.config/hypr/scripts/wallpaper-switch.sh) · [Preview renderer](../hypr/.config/hypr/scripts/wallpaper-picker.sh) · [Logo picker](../hypr/.config/hypr/scripts/fastfetch-logo-picker.sh) · [Fastfetch renderer](../fastfetch/.config/fastfetch/render.py) · [Fish greeting](../fish/.config/fish/functions/__fastfetch_setup_greeting.fish) · [Shortcut browser](../quickshell/.config/quickshell/modules/launcher/KeybindsMode.qml) · [Printed shortcut table](../hypr/.config/hypr/scripts/cheat-sheet-view-all.sh) · [Codex wrapper](../fish/.config/fish/functions/codex.fish) · [Kitty watcher](../kitty/.config/kitty/codex_pointer.py) · [WSL guard](../fish/.config/fish/conf.d/weaselway.fish)

### Appearance, placement and deployment

| Surface | Current behavior | Migration |
|---|---|---|
| **Palette, ANSI and prompt colors** | Matugen generates Kitty output. Special terminal stocks override it for Paper and other palettes. Starship reads the resolved Kitty foreground/background. Zellij and the shortcut table use corresponding ANSI roles. | Generate both formats from one resolved terminal palette. Preserve ANSI 0–15, selection, cursor, foreground/background and link colors where supported. Check light backgrounds and Paper/Ink diff contrast. Keep prompt and editor theme generation independent of the selected terminal. |
| **Font profile** | font.sh derives Kitty font output from the desktop profile and optional Kitty point size. Appearance UI and tests read Kitty output. | Generate Foot font settings from the same committed mono family and selected size policy. Keep existing profile fields valid. Compare actual glyphs and cell sizing under normal and fractional scale. Preserve user overrides, Pixeloid Mono and Cozette. |
| **Appearance and interaction** | Kitty provides appearance settings for padding, opacity, beam, blink and bell, plus scrollback, copy/paste, interrupt, zoom and URLs. Paper forces opacity. Pixel Quest has Kitty-specific tab-bar styling. | Translate supported Foot settings. Choose one effective opacity per terminal and verify Paper at full opacity plus transparent themes. Retain Kitty's native tab styling and programming ligatures on Kitty. |
| **Theme publication and reload** | The theme engine has full and preference-only renders and a staged publication contract. A separate helper reloads Kitty only in the calling graphical session. | Publish Foot's validated managed files atomically with Kitty's. Cover font-only, palette, mode, desktop and wallpaper-derived changes. Continue live Kitty reload. New Foot windows get the current options. Any update for open Foot windows must respect the running foreground program and current session. |
| **Hyprland identity and rules** | Normal Kitty windows get a startup fullscreen reset, opacity policy, touchpad scrolling and swallowing. Role-specific classes govern floating and AI workspace placement. | Add Foot to each applicable shared rule, with intentional exceptions for dedicated roles. Preserve ordinary tiled startup beside maximized windows and avoid conflicting opacity overrides. |
| **Mango, Niri, Umbriel and Weaselway** | Each session has its own binding and window identity behavior. The Windows viewer carries the WSL Wayland desktop. | Verify native app IDs, launch scopes, tiling, focus and frame/opacity behavior across the four sessions. Verify Windows viewer separately from nested Linux. |
| **Install and stow** | Native and WSL plans install Kitty. install.sh deploys the root-owned terminal wrapper. Stow manages Kitty and the initial theme state. The link audit enumerates managed apps. | Add official Arch Foot, a Stow package, managed theme files and link coverage. Preserve existing Kitty configuration and verify old installed wrappers and desktop entries after upgrade. |
| **Docs and regression gates** | README and tests describe Kitty launches, class rules and Kitty theme files. Screenshot labels and historical notes also mention Kitty. | Update current promises and tests that exercise managed terminals. Keep historical baseline data and fixtures that intentionally use Kitty as test input. |

Source files. [Kitty settings](../kitty/.config/kitty/kitty.conf) · [Kitty color template](../matugen/.config/matugen/templates/kitty-colors.conf) · [Terminal stocks](../theme-engine/.config/theme-engine/lib/terminal_palette.py) · [Starship](../theme-engine/.config/theme-engine/lib/starship_prompt.py) · [Font generator](../theme-engine/.config/theme-engine/lib/font.sh) · [Theme contract](../theme-engine/.config/theme-engine/contract.json) · [Publication](../theme-engine/.config/theme-engine/lib/publication.py) · [Reload](../theme-engine/.config/theme-engine/lib/reload.sh) · [Window rules](../hypr/.config/hypr/config/windowrules.lua) · [Installer](../install.sh) · [Stow](../stow.sh)

## 2. What to move away from Kitty

| Decision | Surfaces |
|---|---|
| **Use native Atlas UI** | Wallpaper browsing, text-only Fastfetch logo selection and full shortcut browsing. Use existing native Network and Appearance pages for ordinary setup. Share each utility's catalogue and apply path with its CLI. |
| **Use either terminal through the launch framework** | Shells, Neovim, Yazi, nmtui, system and package transactions, SDDM commands, cursor repair, Claude Code and aichat. These need a real interactive TTY. |
| **Use shared Atlas state** | Default terminal choice, command and window-role resolution, image capability selection, theme generation, the WSL guard and the Paper Codex syntax wrapper. |
| **Keep Kitty-specific capabilities in Kitty** | Native tabs and splits, the existing tab bar, Kitty graphics and its kittens, programming ligatures and the custom Codex pointer watcher. Foot gets compatible image fallbacks and the existing Zellij/compositor choices for grouping. |

Foot rendered Yazi's Orbit PNG through Sixel in the local study. The same study measured a 33 ms window map and 14.6 MiB idle PSS at 2560 × 1440, compared with 92 ms and 97.7 MiB for Kitty. Foot did more CPU work in the paced redraw test. Preserve both options for those different workloads. [Local benchmark and graphics study](/home/aorus/.cache/atlas-terminal-study/report.md) · [Foot manual](https://man.archlinux.org/man/foot.1.en) · [Kitty capabilities](https://sw.kovidgoyal.net/kitty/overview/)

## 3. Framework and delivery order

### A. Separate the desktop tools while Kitty stays selected

1. Open the native text-logo picker from the existing shortcut. Remove animated entries and generation. Share the text catalogue with Appearance Settings and the CLI. Fall back to Arch for retired saved logo names.
2. Extend the native shortcut browser to cover View all and preserve the printable table. Keep wallpaper gallery and Network Settings as the ordinary GUI paths. Preserve independent command-line fallbacks when shell IPC is unavailable.
3. Keep Fastfetch fully text-based. Select the image format for the wallpaper recovery picker according to the receiving terminal, with block art available as a reliable fallback. Treat multiplexer passthrough as a separate capability and test a remote or unknown terminal with the text fallback.
4. Uncouple the Paper Codex default from Kitty while retaining interactive TTY checks and explicit preference precedence. Keep the custom pointer watcher on Kitty.

### B. Route launches through one resolver

Extend the existing open-in-terminal contract. Support a shell when called without a command, preserve the existing command-and-arguments form, and add options for working directory, role/app ID, title and hold. Keep command arguments literal. Use a stable end-of-options delimiter and named roles for cases with shared placement or style.

| Intent | Kitty | Foot |
|---|---|---|
| Normal shell | Preserve kitty.desktop and its UWSM scope | Use standalone foot.desktop or a verified equivalent |
| Execute command | Existing -e or double dash | Pass command after Foot options and double dash |
| Directory | --working-directory | --working-directory or -D |
| Dedicated role and title | --class and --title | --app-id and --title |
| Keep result visible | --hold | --hold or -H |
| Role-specific styling | Kitty -o keys | Foot --override keys and font syntax |

Put the user-session launcher in the shared Stow-managed scripts and keep the currently installed /usr/local/bin/open-in-terminal as a thin compatibility entry for existing MIME wrappers. Update that installed entry through the existing install path and make upgrade verification explicit. The Settings picker, launch resolver and display labels must agree about the effective choice. Keep the path Prefs writes today as authoritative and account for older XDG-only state.

Normalize known Kitty/Foot executable and desktop-entry forms. Preserve an existing custom executable's legacy command invocation. Evaluate availability and session compatibility before choosing a backend. If the preferred app is absent, use the available compatible app and show the unavailable choice clearly in Settings. Report when neither can launch. Resolve the backend before starting a child so each request executes its command once, including package operations.

Call UWSM once at the graphical launch boundary and retain AppLaunch's environment cleanup for apps started by Quickshell. Keep the login repair path capable of launching directly. Use a positive graphical-session marker for WSL shells and retain compositor detection. The text launcher must work with Quickshell stopped.

### C. Generate both terminal configs through the existing theme transaction

Use the final terminal colors after terminal stock overrides as the shared values. An adapter can read the staged terminal palette during the transition, with Starship and both emulators consuming a backend-neutral palette in the resulting framework. Generate fonts from the same profile as Kitty. Include Foot files in the contract, native config validation, full render and font-only publication. Keep the last good theme if a Foot render fails. Test state directories that predate Foot and preserve Paper's opaque terminal behavior.

Install official standalone Foot for native Arch and Arch WSL2. Add the Stow package and check its links. Standalone mode uses the committed config on each future launch and keeps failure isolated to one window. Foot's signals select palettes already loaded in memory. Keep Kitty's current live reload. Treat a later Foot palette refresh at an idle Atlas shell prompt as a separate verified improvement. Font and layout changes apply to newly opened Foot windows. Consider footclient only after its shared-process config and lifecycle trade-offs have been measured. [Foot config](https://man.archlinux.org/man/foot.ini.5.en) · [Foot server and signals](https://man.archlinux.org/man/foot.1.en) · [Arch package](https://archlinux.org/packages/extra/x86_64/foot/)

### D. Enable the Settings choice and verify the real entry points

Expose the two supported options in the existing Terminal row once the launcher and rendered config are ready. The help text should explain that new windows use the selection and that app-specific Kitty and Foot entries still open the named app. Use Foot for missing prefs and allow selecting Kitty as the ordinary rollback. Existing sessions stay open during a switch.

| Verification | Required evidence |
|---|---|
| **Preference and upgrade** | Clean install, existing install, restow and live service reload. Open via Super+, and inspect the actual Terminal row. Test persistence, missing/malformed state, legacy executable values, custom XDG state and an unavailable backend. |
| **Real entry points and arguments** | Exercise Super+Return on all four compositors, generic Terminal actions, named apps, Thunar, Yazi and Ctrl+T, Neovim/Yazi MIME association launches, editor paths, package/Appearance transactions, SDDM hold and AI routing. Use stub transaction commands when verifying package argv and real TTY ownership. |
| **Window behavior** | Check focus, window ID, scope, normal tiling beside a maximized window, Yazi and AI placement, taskbar grouping, opacity and lock/unlock with each terminal active. |
| **Native UI and recovery** | Capture the Fastfetch picker, complete shortcut browser and wallpaper gallery via normal entry points. Inspect screenshots and verify keyboard selection and copy. In isolation stop Quickshell and exercise wallpaper, print/text fallbacks, nmtui and early cursor repair. |
| **Themes and images** | Pixel Quest, Home Computer, Paper, Ink, light/dark and a manual font override. Verify Paper diff contrast, live Kitty reload, new Foot windows picking up committed changes, Foot Yazi Sixel, narrow Fastfetch output and the Kitty pointer behavior. Run theme publication/parity, settings-index, motion and relevant shortcuts gates. Exercise the Apps Audio selector and integrated mixer after the Settings changes. |
| **WSL and performance** | Test Windows-terminal auto-start, graphical shells, SSH and terminal-only opt-out in the real Weaselway viewer. Verify native Arch and WSL install plans. Re-measure launch-to-map, prompt readiness and idle memory for each backend with the real Atlas config to catch launcher overhead. Keep nested and physical results distinct. |

Explicit Kitty app entries continue to open Kitty with Foot selected. Switching back in Settings uses the same Kitty package and theme contract.
