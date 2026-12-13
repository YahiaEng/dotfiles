.pragma library

function range(from, to, step, visit) {
    for (let x = from; x < to; x += step) visit(x);
}

function grassland({w, h, p, draw}, floorAt) {
    range(0, w, 1, x => {
        const y = floorAt(x);
        draw(p.ink, x, y, 1, h - y);
        draw(p.deep, x, y + 2, 1, Math.min(h - y - 3, 6));
        draw(p.moss, x, y + 1, 1);
        draw(p.leaf, x, y, 1);
        if ((x * 17 % 19) < 4)
            draw(p.side, x, y + 3 + (x % 4), 1);
        if (x * 7 % 23 < 4)
            draw(p.tip, x, y - 1, 1);
    });
}

function bush({p, draw}, x, floor, type) {
    draw(p.moss, x - 2, floor - 2, 7, 3);
    draw(p.leaf, x, floor - 3, 4, 2);
    draw(p.tip, x + 1, floor - 4, 2);
    if (type === 0) draw(p.glow, x + 2, floor - 3, 1);
}

function oak({p, draw}, x, y, h, spread) {
    draw(p.ink, x - 2, y - h + 4, 5, h - 3);
    draw(p.cedar, x - 1, y - h + 5, 2, h - 5);
    draw(p.side, x - 3, y - 2, 7, 2);
    const top = y - h;
    draw(p.ink, x - spread - 1, top + 3, 2 * spread + 3, 8);
    draw(p.moss, x - spread, top + 2, 2 * spread + 1, 7);
    draw(p.leaf, x - spread + 1, top + 1, spread + 3, 4);
    draw(p.leaf, x - 3, top, spread + 4, 4);
    draw(p.moss, x + 2, top + 6, spread + 1, 5);
    draw(p.tip, x - spread + 1, top + 2, 4);
    draw(p.tip, x + 1, top, 4);
    draw(p.deep, x - 1, top + 5, 4, 2);
    draw(p.leaf, x - spread, top + 6, 4, 2);
}

function pine({p, draw}, x, y, h) {
    draw(p.cedar, x, y - h + 1, 2, h - 1);
    for (let tier = 0; tier < 4; tier++) {
        const w = 2 + tier * 2;
        const top = y - h + Math.floor(tier * (h - 4) / 4);
        draw(p.ink, x - tier - 1, top + 1, w + 2, 4);
        draw(p.moss, x - tier, top, w, 4);
        draw(p.leaf, x - tier, top + 1, Math.floor(w * 0.6), 2);
        draw(p.tip, x - tier, top, 2);
    }
}

function wall({p, draw}, x, y, width, height) {
    draw(p.ink, x - 1, y - 1, width + 2, height + 1);
    draw(p.side, x, y, width, height);
    draw(p.stone, x, y, width - 2, height - 1);
    draw(p.lit, x, y, width, 1);
    range(y + 3, y + height, 4, row => {
        draw(p.side, x, row, width);
        range(x + 3 + (row % 8), x + width - 1, 8, seam => draw(p.side, seam, row - 2, 1, 2));
    });
}

function arch({p, draw}, x, floor, width, height, bars = false) {
    const cap = floor - height;
    const curb = Math.max(2, Math.round(width / 5));
    draw(p.lit, x + curb - 1, cap - 1, width - 2 * curb + 2, 1);
    draw(p.ink, x + curb, cap, width - 2 * curb, 2);
    draw(p.deep, x + 1, cap + 2, width - 2, 2);
    draw(p.ink, x, cap + 4, width, height - 4);
    draw(p.side, x + width - 1, cap + 4, 1, height - 4);
    if (bars) {
        range(x + 2, x + width - 1, 3, bar => draw(p.stone, bar, cap + 4, 1, height - 4));
        draw(p.lit, x + 1, cap + 7, width - 2);
    }
}

function lantern({p, draw}, x, y) {
    draw(p.ink, x - 1, y, 3, 5);
    draw(p.glow, x, y + 1, 1, 3);
}

function house(g, x, floor, w, height, peak, awning = false) {
    const {p, draw} = g;
    const eaves = floor - height;
    draw(p.ink, x, eaves, w, height);
    draw(p.stone, x + 1, eaves + 1, w - 3, height - 1);
    draw(p.cedar, x + 1, eaves + 5, w - 2);
    for (let row = 0; row < peak; row++) {
        const inset = Math.round((peak - row - 1) * (w - 4) / (2 * peak));
        const left = x - 2 + inset;
        const span = w + 4 - 2 * inset;
        draw(p.ink, left - 1, eaves - peak + row, span + 2);
        draw(row % 3 === 0 ? p.rust : p.cedar, left, eaves - peak + row, span);
        draw(p.rust, left, eaves - peak + row, Math.max(2, Math.floor(span * 0.36)));
    }
    draw(p.ink, x - 2, eaves, w + 4);
    draw(p.lit, x - 1, eaves + 1, w + 2);
    range(x + 3, x + w - 3, 7, wx => {
        lantern(g, wx + 1, eaves + 3);
        if (height >= 14) lantern(g, wx + 1, eaves + 9);
    });
    draw(p.ink, x + Math.floor(w / 2) - 1, floor - 4, 4, 4);
    if (awning) {
        draw(p.ink, x - 1, floor - 5, w + 2, 2);
        range(x, x + w, 3, i => draw((i - x) % 6 === 0 ? p.glow : p.rust, i, floor - 6, Math.min(3, x + w - i), 2));
    }
}

function tower(g, x, floor, w, height) {
    const {p, draw} = g;
    wall(g, x, floor - height, w, height);
    range(x, x + w - 1, 5, i => {
        draw(p.lit, i, floor - height - 2, 3, 2);
        draw(p.stone, i, floor - height - 1, 3);
    });
    draw(p.side, x - 1, floor - height + 2, w + 2);
    if (w > 9) lantern(g, x + Math.floor(w / 2), floor - height + 4);
}

function bird({p, draw}, x, y) {
    draw(p.ink, x - 2, y + 1, 5, 2);
    draw(p.tip, x + 1, y, 2, 1);
    draw(p.glow, x + 3, y + 1, 1);
}

function waterfall({p, draw}, x, y, bottom, width) {
    draw(p.deep, x - 1, y, width + 2, bottom - y);
    draw(p.wet, x, y, width, bottom - y);
    draw(p.foam, x, y + 1, 1, bottom - y - 2);
    draw(p.foam, x + 2, y + 3, 1, Math.max(1, bottom - y - 6));
    draw(p.foam, x - 3, bottom - 1, width + 6);
}
