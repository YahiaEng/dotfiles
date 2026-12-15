# AI menu artwork

## Purpose

Keep AI entries recognizable at menu size in each desktop theme.

## Ownership

- `marks/` holds the SVG artwork from [Lobe Icons](https://github.com/lobehub/lobe-icons/tree/c71762f85b4eb965f369de91a1063cd5cebbd623/packages/static-svg/icons). Keep the [MIT license](LICENSE) with the source.
- `generate.py` draws transparent symbol masks for Atlas, Pixel Quest, Windows, macOS, and Paper. `themed/` holds their published PNGs. Home Computer uses the shell's [HomeIcon drawings](../../home-icons.js).

## Local Contracts

- Match the menu's own icon family, size, alignment, and selection colors. Draw recognizable brand silhouettes directly in that style. Use the existing menu glyphs for actions and the workspace sparkle.
- Atlas uses rounded symbols, Windows uses sharp corners, and macOS uses outlines. Paper and Ink share pen drawings colored by the active palette. Pixel Quest uses hand-set pixels inside the standard menu tile. Home Computer uses outlined polygons and muted fills in the native renderer.

## Work Guidance

- Check each drawing beside the neighboring menu icons at actual size. Keep source marks, the generator, and published artwork in sync.

## Verification

- Run `python quickshell/.config/quickshell/modules/launcher/icons/generate.py` with librsvg installed. Verify the AI submenu, ComfyUI actions, and command search in all six styles and Paper Ink.

## Child DOX Index
