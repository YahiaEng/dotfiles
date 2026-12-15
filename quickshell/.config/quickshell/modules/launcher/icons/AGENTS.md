# AI menu artwork

## Purpose

Keep AI entries recognizable at menu size in each desktop theme.

## Ownership

- `marks/` holds the SVG artwork from [Lobe Icons](https://github.com/lobehub/lobe-icons/tree/c71762f85b4eb965f369de91a1063cd5cebbd623/packages/static-svg/icons). Keep the [MIT license](LICENSE) with the source.
- `generate.py` owns the per-theme materials, palette, and action drawings. `themed/` holds the published PNGs used by the launcher.

## Local Contracts

- Preserve the named brands' silhouettes. Give each theme its own palette and treatment for the marks. Keep the Open ComfyUI arrow and stop symbol distinct from the ComfyUI group.
- Atlas uses violet enamel and mint trims. Pixel Quest uses stepped 24-pixel artwork. Home Computer uses CRT phosphor and raised plastic. Windows uses layered colored tiles. macOS uses polished squircles. Paper and Ink use folded sheets with contrasting pigments.
- Include a generated icon for every AI menu node in every pack. Render the assets with `rsvg-convert` so the shell loads them locally.

## Work Guidance

- Change the source marks or generator and regenerate the PNGs. Inspect all marks at their 24-pixel menu size as well as enlarged.

## Verification

- Run `python quickshell/.config/quickshell/modules/launcher/icons/generate.py`. Verify the main menu and command search in all six styles and Paper Ink.

## Child DOX Index
