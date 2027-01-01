# Desktop commands and diagnostics

## Purpose

Own shared launch, session, utility, and diagnosis commands.

## Ownership

- `atlas-terminal` chooses Foot or Kitty from the saved terminal preference. `app-launch` owns UWSM app launch and scope handling.
- The session helpers coordinate shared compositor behavior. The test directory owns the regression fixtures and drivers.
- `atlas-comfyui` owns the pinned ComfyUI runtime and its user service. `atlas-comfyui-window.py` owns the dedicated WebKitGTK window. `atlas-comfy-models.py` owns model imports.

## Local Contracts

- `quickshell-doctor` compares signed changes on every edge with `bar surfacePlan` by output name. Check each registered window’s own reservation permission, including nested surfaces. Match exact namespaces before prefixes and keep shared panel bodies free of namespace overrides.

- Report each output’s actual bar edge to `bar-watchdog.sh`. Check the left or right edge for vertical placements and the bottom edge for horizontal Mosaic.
- Preserve literal argv, title, working directory, app ID, and hold semantics for terminal callers. Retain standalone operation for recovery paths that run while Quickshell is unavailable.
- In Weaselway sessions rooted at `/`, open interactive terminals in `$HOME` unless the caller supplies a directory or command.
- Keep explicit menu and Settings routes on the shell IPC path where the command already uses it.
- `atlas-wallpaper-thumb --catalog` keeps wallpaper folders contiguous across locales. Preserve the exact relative paths for lookup and application.
- `atlas-wallpaper-thumb --details PATH` returns the oriented dimensions or video label and up to four color swatches as JSON. Sample the 640-pixel poster on demand, leaving gallery startup and wallpaper selection independent of this work.
- `atlas-wallpaper-thumb --batch PATH ...` flushes one file URI per input in order. A failed image emits `-` on stdout and a diagnostic on stderr so later responses stay aligned.
- The WSL llvmpipe path in `quickshell-launch.sh` defaults to two renderer workers. Respect an explicit `LP_NUM_THREADS` and keep the saved environment list paired with Quickshell’s `AppLaunch.qml`.
- `atlas-web-app` adds HTTP(S) sites to `${XDG_DATA_HOME:-$HOME/.local/share}/atlas-web-apps/apps.json`. Launch each site in its own single-instance WebKitGTK window with separate data and cache directories keyed by app ID. YouTube is built in.
- ComfyUI starts on demand at `127.0.0.1:8188`. Focus the AI workspace and present a single desktop window with application ID `io.github.yahiaeng.AtlasComfyUI`. Use a dedicated WebKitGTK data and cache directory. Keep the server, models, and generated files in `${XDG_DATA_HOME:-$HOME/.local/share}/atlas-comfyui`. Setup logs live under the user's state directory.
- Use the pinned upstream source with an isolated Python environment. Setup selects NVIDIA CUDA when available and CPU otherwise. `ATLAS_COMFY_TORCH_BACKEND` can select a PyTorch wheel backend before the first install.
- Install ComfyUI Manager from the pinned source's `manager_requirements.txt` and enable it on startup. Upgrade existing environments in place on the next cold launch. Create the data directory's `custom_nodes/` before Manager scans it.
- Civitai imports accept model page and direct download links from `civitai.com` and `civitai.red`. Use the linked domain for metadata and download requests. Send API keys on the initial Civitai request and drop them on redirects. Preserve interrupted downloads for retry and place SafeTensors in the corresponding ComfyUI model folders after they match the expected SHA-256.
- ComfyUI actions create `~/ComfyUI Models` as a shortcut to the active model directory and initialize its common type folders. Respect an existing home entry at that name. Open the active directory directly when the shortcut points elsewhere or cannot be created.

## Work Guidance

- When checking a command exposed by a shortcut or menu, test the public entry point and the relevant compositor.

## Verification

- `keybind-doctor` checks the flat `AQ_DRM_DEVICES` block in `keybinds.lua` against the selected compositor’s environment. Only Weaselway should register Show Windows.
- `settings-index-check` verifies page and search registrations, subpages and exact coverage of all registered pages by the six visual collections.
- Use `keybind-doctor`, `quickshell-doctor`, `settings-index-check`, and `motion-lint` as appropriate.
- `hypr-equivalence-check` reads the selected compositor's environment to identify Weaselway. Keep its display and game input checks specific to that session. Resolve relative Stow links through their physical parent directories.
- Run `python hypr/.config/hypr/scripts/tests/atlas-comfy-models-test.py` for Civitai file selection, resume, integrity, and redirect checks.

## Child DOX Index

- [Desktop regression suites](tests/AGENTS.md) covers `tests/`.
