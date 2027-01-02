# Theme engine package

## Purpose

Render and publish one desktop appearance across Atlas Shell and its apps.

## Ownership

- `.config/theme-engine/theme-apply` owns appearance application. `desktops/`, `palettes/`, and `presets/` declare the catalog. `contract.json` lists outputs.
- The engine delegates rendering and publication to `lib/` and cursor artwork to `cursor/`.
- `file-icons/` holds the reference sprites and credits for the six Atlas file icon themes. `lib/luciole_theme.py` owns the published themes and their lookup names.
- `.config/theme-engine/zen-first-run` provisions the first Zen profile with the native transparency preferences, the generated chrome link, and signed Zen Internet with the Atlas layout defaults.

## Local Contracts

- The Atlas catalog lists Pacman, Spine, Folio, Mosaic, Cove and Console. Publish the shared orientation as `horizontal`, `vertical-left` or `vertical-right`. Display overrides belong to Quickshell.
- The macOS desktop uses a muted light scheme, blue accents and distinct glide and window timing. Preserve explicit alternative palette choices and the existing Golden Coast wallpaper selection.
- `.config/theme-engine/fantasy-gradients.json` preserves the approved gradients. In a shared 256-unit square, draw the sweep along `[x1,y1,x2,y2]` at `sweepOffsets`, then overlay radial glows in order using the offset and opacity pairs in `glowStops`. The matching files under `palettes/` provide solid UI roles.
- Keep static palettes and wallpaper-derived Material You on the same generation pipeline. Runtime output lives under `~/.local/state/theme/`.
- `theme-preview` returns the ordered palette catalog on stdout. Reuse complete results under the user cache only while the renderer, template, presets, macOS override and resolved wallpaper still match. Isolate concurrent renders and publish the cache atomically.
- Update the stowed template or generator for durable fixes. Update the output contract when adding or relocating a generated artifact.
- Run Zen's setup against an empty profile root. Preserve existing profiles and use the regular signed addon and browser storage API.

## Work Guidance

- Use `theme-preview` for previews and the normal theme application entry point for full write-path verification.

## Verification

- Run `verify/theme-preview-test.sh` for preview rendering and cache changes.
- Run `theme-parity` and `verify/theme-publication-test.sh` when changing engine outputs or application behavior.

## Child DOX Index

- [Theme generation and publication](.config/theme-engine/lib/AGENTS.md) covers `.config/theme-engine/lib/`.
- [Atlas cursor artwork](.config/theme-engine/cursor/AGENTS.md) covers `.config/theme-engine/cursor/`.
