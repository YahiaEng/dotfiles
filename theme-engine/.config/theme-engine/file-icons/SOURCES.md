The reference `chest.png` and `scroll.png` are recolored crops of Kenney’s
Roguelike/RPG pack, converted to 16×16 by Lynn Evers. Both are CC0. The source sprite
coordinates are column 13, row 7 and column 44, row 15, counting from zero.
[Source archive and license](https://opengameart.org/content/roguelikerpg-pack-1700-tiles)

Atlas draws the approved icons in `../lib/luciole_icon_art.py` and
`../lib/luciole_platform_icons.py`. Each pack carries its approved material
colors. Paper uses the Ink artwork in dark mode.
[Approved icon review](https://luciole-icon-redesign-review.nuttyspice512.chatgpt.site)

| Pack | File artwork |
| --- | --- |
| Atlas | Violet faces, centered symbols, and mint bevels |
| Pixel Quest | Inventory chests, rolled scrolls, and stepped sprites |
| Home Computer | Closed plastic cases, recessed labels, and phosphor displays |
| Windows | Amber folders, colored Places, file association badges, and a squared recycle bin |
| macOS | Wide blue folders, paper thumbnails, and low-profile silver devices |
| Paper and Ink | Pen outlines, folds, and clear paper faces |

`python verify/file-icon-packs-test.py` checks the generated lookup names and
compares canonical icons in grayscale on light and dark backgrounds. It also
checks symbol containment, contrast, and the Pixel Quest scroll rollers.
