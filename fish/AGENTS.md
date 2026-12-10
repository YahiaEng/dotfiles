# Fish shell

## Purpose

Own interactive shell configuration, integrations, and the shared Starship base.

## Ownership

- `.config/fish/config.fish` initializes Fish; `functions/` owns prompt and command wrappers. `.config/starship_base.toml` is an input to the theme engine.

## Local Contracts

- Keep the themed Fastfetch greeting tied to the first prompt. Reuse its captured data when resizing, preserve typed input, and honor an explicit `STARSHIP_CONFIG`.
- Keep first-run plugin provisioning off the interactive prompt path. The managed Starship prompt uses Git for status checks.

## Work Guidance

- Fish plugins write host-local files. Restow or link a new tracked function, and leave plugin-owned files alone.

## Verification

- Use `fish -n` and an interactive PTY or terminal launch. Test startup, first command, and reflow on prompt changes.

## Child DOX Index
