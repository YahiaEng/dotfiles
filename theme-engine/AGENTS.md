# Theme engine package

## Purpose

Render and publish one desktop appearance across Atlas Shell and its apps.

## Ownership

- `.config/theme-engine/theme-apply` owns appearance application. `desktops/`, `palettes/`, and `presets/` declare the catalog. `contract.json` lists outputs.
- The engine delegates rendering and publication to `lib/` and cursor artwork to `cursor/`.

## Local Contracts

- Keep static palettes and wallpaper-derived Material You on the same generation pipeline. Runtime output lives under `~/.local/state/theme/`.
- Update the stowed template or generator for durable fixes. Update the output contract when adding or relocating a generated artifact.

## Work Guidance

- Use `theme-preview` for previews and the normal theme application entry point for full write-path verification.

## Verification

- Run `theme-parity` and `verify/theme-publication-test.sh` when changing engine outputs or application behavior.

## Child DOX Index

- [Theme generation and publication](.config/theme-engine/lib/AGENTS.md) covers `.config/theme-engine/lib/`.
- [Atlas cursor artwork](.config/theme-engine/cursor/AGENTS.md) covers `.config/theme-engine/cursor/`.
