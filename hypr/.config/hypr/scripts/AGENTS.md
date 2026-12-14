# Desktop commands and diagnostics

## Purpose

Own shared launch, session, utility, and diagnosis commands.

## Ownership

- `atlas-terminal` chooses Foot or Kitty from the saved terminal preference. `app-launch` owns UWSM app launch and scope handling.
- The session helpers coordinate shared compositor behavior. The test directory owns the regression fixtures and drivers.
- `atlas-comfyui` owns the pinned ComfyUI runtime and its user service. `atlas-comfy-models.py` owns the Pony preset and Civitai imports.

## Local Contracts

- Preserve literal argv, title, working directory, app ID, and hold semantics for terminal callers. Retain standalone operation for recovery paths that run while Quickshell is unavailable.
- Keep explicit menu and Settings routes on the shell IPC path where the command already uses it.
- ComfyUI starts on demand at `127.0.0.1:8188` and opens through the shared AI browser route. Keep its runtime, weights, and generated files in `${XDG_DATA_HOME:-$HOME/.local/share}/atlas-comfyui`. Setup logs live under the user's state directory.
- Use the pinned upstream source with an isolated Python environment. Setup selects NVIDIA CUDA when available and CPU otherwise. `ATLAS_COMFY_TORCH_BACKEND` can select a PyTorch wheel backend before the first install.
- Install ComfyUI Manager from the pinned source's `manager_requirements.txt` and enable it on startup. Upgrade existing environments in place on the next cold launch. Create the data directory's `custom_nodes/` before Manager scans it.
- Civitai imports place verified SafeTensors in the corresponding ComfyUI model folders. Preserve interrupted downloads for retry and keep API keys in the request process. Publish a file only after it matches the expected SHA-256.
- ComfyUI actions create `~/ComfyUI Models` as a shortcut to the active model directory and initialize its common type folders. Respect an existing home entry at that name. Open the active directory directly when the shortcut points elsewhere or cannot be created.

## Work Guidance

- When checking a command exposed by a shortcut or menu, test the public entry point and the relevant compositor.

## Verification

- Use `keybind-doctor`, `quickshell-doctor`, `settings-index-check`, and `motion-lint` as appropriate.
- Run `python hypr/.config/hypr/scripts/tests/atlas-comfy-models-test.py` for Civitai file selection, resume, integrity, and redirect checks.

## Child DOX Index

- [Desktop regression suites](tests/AGENTS.md) covers `tests/`.
