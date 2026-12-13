.pragma library
.import "questStructures.js" as Structures

const tile = 2;
const designs = [
    { value: "canopy-road", display: "Canopy Road" },
    { value: "floodgate-market", display: "Floodgate Market" },
    { value: "buried-keep", display: "Buried Keep" }
];

const schemes = {
  canopy: { ink: '#23242c', deep: '#393637', side: '#564536', stone: '#8a6646', lit: '#b78b57',
    cedar: '#453d42', rust: '#994e42', moss: '#365849', leaf: '#547849', tip: '#8fa553',
    glow: '#f5c273', wet: '#397d84', foam: '#95c3a4' },
  river: { ink: '#202438', deep: '#2c3b53', side: '#455773', stone: '#67748b', lit: '#a3a8b0',
    cedar: '#62424b', rust: '#b96645', moss: '#356866', leaf: '#4f8c75', tip: '#92b577',
    glow: '#f5ca77', wet: '#388eac', foam: '#8bd3c5' },
  hollow: { ink: '#221e32', deep: '#352d46', side: '#50405d', stone: '#725673', lit: '#a88391',
    cedar: '#47384e', rust: '#9b5753', moss: '#435654', leaf: '#678262', tip: '#9ba461',
    glow: '#ffd084', wet: '#438e94', foam: '#87c2b1' }
};

function canopyFloor(x) {
    return 24 + Math.floor(Math.sin(x / 17) + Math.sin(x / 8) * 0.8);
}

function floorAt(design, x, width, right) {
    if (design === "buried-keep")
        return 29;
    if (design === "floodgate-market")
        return 27 - Math.max(0, Math.min(6, Math.round((x - right) / 3), Math.floor((width - x) / 3)));
    return canopyFloor(x);
}

function patrolHome(index, left, right, width) {
    return [left * 0.32, left * 0.91, right + (width - right) * 0.11, right + (width - right) * 0.72][index];
}

function shoulderLevel(g, x, edge, step) {
    const reach = Math.max(1, Math.min(24, Math.floor((g.right - g.left) / 4)));
    const depth = Math.min(x - g.left, g.right - 1 - x);
    return g.top + Math.round((edge - g.top) * Math.ceil(Math.max(0, reach - depth) / step)
        / Math.ceil(reach / step));
}

function earthPlatform(g, rocky) {
    const { p, draw, left, right } = g;
    Structures.range(left, right, 1, x => {
        const edge = rocky ? 14 + Math.round(Math.sin(x / 34) + Math.sin(x / 13)) : canopyFloor(x);
        const y = shoulderLevel(g, x, edge, rocky ? 5 : 3);
        draw(p.ink, x, y, 1, 32 - y);
        draw(p.deep, x, y + 1, 1, 27 - y);
        draw(rocky ? p.stone : p.leaf, x, y, 1);
        draw(p.side, x, y + 1, 1);
        if (rocky) {
            const crack = (x + Math.floor(x / 23) * 2) % 13;
            const shoulder = Math.min(x - left, right - x);
            if (shoulder < 25) {
                draw(p.side, x, y + 3 + Math.floor(shoulder / 6), 1, 2);
                if (crack < 9)
                    draw(p.stone, x, y + 3 + Math.floor(shoulder / 6), 1);
            } else if (crack < 7) {
                draw(p.side, x, y + 3 + Math.floor(x / 4) % 3, 1);
            }
            draw(p.side, x, 30, 1);
        } else {
            if (x % 12 < 7)
                draw(p.moss, x, y + 3, 1);
            if (x % 17 < 9)
                draw(p.side, x, 27 + x % 4, 1);
        }
    });
}

function riverBridge(g) {
    const { p, draw, left, right } = g;
    Structures.range(left, right, 1, x => {
        const y = shoulderLevel(g, x, 22, 4);
        draw(p.ink, x, y, 1, 25 - y);
        draw(p.deep, x, y + 1, 1, 23 - y);
        draw(p.lit, x, y, 1);
        draw(p.side, x, 23, 1);
        if (x % 9 < 7)
            draw(p.stone, x, 24, 1);
    });
    // Keep the surface and its reflections in the same channel as the banks.
    for (const x of [left + 8, Math.floor((left + right) / 2) - 2, right - 12]) {
        draw(p.ink, x - 1, 24, 6, 7);
        draw(p.side, x, 25, 4, 5);
        draw(p.stone, x, 25, 1, 4);
        draw(p.wet, x - 2, 31, 8);
    }
}

function mineEntrance(g, x) {
    const { p, draw } = g;
    // The shelter opens onto the surface on the left. Its lit ladder
    // continues past the rock line to the cellar's floor.
    draw(p.ink, x - 12, 7, 24, 3);
    draw(p.cedar, x - 10, 5, 19, 2);
    draw(p.rust, x - 7, 3, 13, 2);
    draw(p.lit, x - 11, 7, 22);
    draw(p.ink, x - 10, 9, 19, 7);
    draw(p.side, x - 10, 9, 2, 5);
    draw(p.lit, x - 10, 10, 1, 4);
    draw(p.stone, x + 8, 9, 2, 6);
    draw(p.cedar, x - 14, 13, 15, 3);
    draw(p.lit, x - 14, 13, 15);
    draw(p.stone, x - 17, 15, 5);
    draw(p.ink, x - 2, 10, 9, 19);
    draw(p.stone, x - 2, 15, 1, 11);
    draw(p.lit, x + 1, 10, 1, 17);
    draw(p.stone, x + 5, 10, 1, 17);
    Structures.range(11, 28, 3, y => draw(p.rust, x + 1, y, 5));
    Structures.lantern(g, x - 4, 9);
}

function canopy(g) {
    const {w, p, draw, at} = g;
    const ground = canopyFloor;
    const span = Math.max(33, at(.15));
    Structures.grassland(g, ground);
    Structures.range(9, at(.24), 16, x => Structures.oak(g, x, ground(x), 14 + x % 8, 7 + x % 5));
    const west = at(.10);
    Structures.house(g, west, 24, Math.round(span * .38), 10, 6);
    Structures.house(g, west + Math.round(span * .3), 24, Math.round(span * .42), 15, 7);
    Structures.house(g, west + Math.round(span * .78), 25, Math.round(span * .32), 9, 6, true);
    const trunk = at(.265);
    Structures.oak(g, trunk, 25, 23, 15);
    Structures.lantern(g, trunk - 8, 12);
    draw(p.side, trunk + 5, 22, 21, 2);
    draw(p.lit, trunk + 5, 22, 21);
    Structures.waterfall(g, trunk + 23, 22, 31, 3);
    const axle = trunk + 29;
    draw(p.ink, axle - 3, 22, 9, 6);
    draw(p.side, axle - 4, 23, 10, 4);
    draw(p.lit, axle - 2, 22, 6, 1);
    draw(p.lit, axle - 3, 25, 8, 1);
    draw(p.stone, axle, 23, 2, 5);
    Structures.bird(g, trunk + 3, 1);

    const keep = at(.66);
    const masonry = Math.max(37, at(.192));
    Structures.wall(g, keep, 13, masonry, 12);
    Structures.tower(g, keep, 25, 13, 17);
    Structures.tower(g, keep + Math.round(masonry * .25), 24, 21, 21);
    Structures.tower(g, keep + Math.round(masonry * .71), 25, 17, 16);
    const gate = keep + Math.round(masonry * .49);
    Structures.arch(g, gate, 25, 21, 11, true);
    Structures.lantern(g, gate - 3, 16);
    Structures.lantern(g, gate + 22, 16);
    Structures.range(keep + masonry - 9, w - 2, 15, x => Structures.pine(g, x, ground(x), 14 + x % 7));
    Structures.range(6, w, 12, x => {
        if (x % 17 < 9) Structures.bush(g, x, ground(x), x % 3);
    });
    earthPlatform(g, false);
}

function river(g) {
    const { w, p, draw, at } = g;
    draw(p.deep, 0, 28, w, 4);
    draw(p.wet, 0, 27, w, 2);
    Structures.range(2, w, 13, x => {
        draw(p.foam, x, 27 + Math.floor(x / 19) % 2, 3 + x % 6);
        draw(p.wet, x + 4, 30, 3 + x % 3);
    });
    const ruin = at(.065);
    const span = Math.max(28, at(.20));
    Structures.wall(g, ruin, 17, span, 12);
    Structures.tower(g, ruin + 4, 28, 12, 19);
    Structures.tower(g, ruin + Math.round(span * .28), 24, 17, 21);
    Structures.tower(g, ruin + Math.round(span * .65), 28, 12, 17);
    Structures.arch(g, ruin + Math.round(span * .48), 28, 13, 11);
    Structures.arch(g, ruin + Math.round(span * .81), 28, 11, 10, true);
    Structures.waterfall(g, ruin + Math.round(span * .32), 15, 29, 5);
    Structures.waterfall(g, ruin + span - 5, 23, 29, 4);
    Structures.oak(g, ruin + 1, 27, 17, 8);
    Structures.range(3, ruin - 1, 7, x => Structures.bush(g, x, 28, x % 3));

    const town = at(.63);
    const dock = at(.94) - town;
    Structures.range(town + 4, town + dock, 9, x => {
        draw(p.ink, x, 18, 3, 12);
        draw(p.cedar, x, 18, 1, 11);
    });
    draw(p.cedar, town - 6, 21, dock + 16, 3);
    draw(p.lit, town - 6, 21, dock + 16);
    Structures.house(g, town + 1, 21, Math.round(dock * .23), 10, 6);
    Structures.house(g, town + Math.round(dock * .25), 21, Math.round(dock * .27), 13, 8);
    Structures.house(g, town + Math.round(dock * .58), 21, Math.round(dock * .18), 8, 5, true);
    Structures.house(g, town + Math.round(dock * .79), 21, Math.round(dock * .21), 14, 6);
    Structures.wall(g, town + Math.round(dock * .48), 21, Math.round(dock * .36), 8);
    Structures.arch(g, town + Math.round(dock * .56), 29, Math.round(dock * .19), 7, true);
    Structures.pine(g, town + dock + 12, 27, 20);
    Structures.range(at(.94), w - 1, 8, x => Structures.bush(g, x, 28, x % 3));

    riverBridge(g);
    for (const x of [g.left - 19, g.right + 3]) {
        draw(p.cedar, x, 24, 16, 2);
        draw(p.lit, x, 24, 16);
        draw(p.cedar, x + 1, 26, 2, 5);
        draw(p.cedar, x + 13, 26, 2, 5);
    }
    for (const x of [at(.335), at(.59)]) {
        Structures.lantern(g, x, 17);
        draw(p.cedar, x, 21, 2, 7);
    }
    Structures.bird(g, ruin + 2, 4);
}

function hollow(g) {
    const {w, at, p, draw} = g;
    const ground = x => 14 + Math.round(Math.sin(x / 34) + Math.sin(x / 13));
    Structures.grassland(g, ground);
    Structures.range(8, at(.27), 15, x => Structures.pine(g, x, ground(x), 8 + x % 4));
    const camp = at(.10);
    Structures.house(g, camp, 15, Math.max(15, at(.05)), 7, 4, true);
    Structures.house(g, camp + Math.max(16, at(.055)), 15, Math.max(15, at(.065)), 8, 5);
    Structures.range(at(.20), at(.30), 10, x => Structures.bush(g, x, ground(x), x % 3));
    const cell = at(.08);
    const leftW = Math.round(at(.31) - cell);
    draw(p.side, cell - 1, 17, leftW + 2, 14);
    draw(p.ink, cell, 18, leftW, 12);
    Structures.range(cell + 4, cell + leftW - 4, 23, x => {
        draw(p.deep, x - 4, 18, 15, 1);
        draw(p.stone, x, 27, 5, 2);
        Structures.lantern(g, x + 5, 21);
    });
    mineEntrance(g, at(.285));

    const keep = at(.66);
    Structures.wall(g, keep - 1, 11, at(.22), 5);
    Structures.tower(g, keep, 15, 13, 9);
    Structures.tower(g, keep + at(.09), 14, 16, 11);
    Structures.tower(g, keep + at(.183), 14, 14, 8);
    const right = at(.965);
    const cross = at(.56);
    draw(p.stone, cross, 28, right - cross);
    Structures.range(cross, right, 14, x => draw(p.deep, x + 2, 30, 7));
    for (const [from, to, bars] of [[.58, .66, false], [.67, .81, true], [.82, .95, false]]) {
        const x = at(from);
        const width = at(to) - x;
        Structures.wall(g, x - 2, 17, width + 4, 12);
        Structures.arch(g, x, 29, width, 11, bars);
        Structures.lantern(g, x - 2, 22);
        if (!bars) {
            Structures.range(x + 7, x + width - 2, 11, i => {
                draw(p.side, i, 22, 5, 1);
                draw(p.ink, i + 1, 23, 3, 1);
            });
            draw(p.wet, x + 2, 28, width - 3, 1);
        }
    }
    for (const x of [at(.856), at(.889), at(.925)]) {
        draw(p.wet, x, 25, 1, 4);
        draw(p.foam, x - 3, 24, 7, 1);
        draw(p.wet, x - 2, 23, 5, 1);
        draw(p.wet, x - 3, 25, 7, 1);
    }
    Structures.range(at(.89), w - 3, 13, x => Structures.pine(g, x, ground(x), 8 + x % 4));
    earthPlatform(g, true);
    const passage = Math.min(at(.285) + 5, g.left);
    const stretch = cross - passage + 2;
    draw(p.ink, passage, 27, stretch, 3);
    draw(p.side, passage, 26, stretch);
    draw(p.side, passage, 30, stretch);
    Structures.range(passage + 9, cross, 23, x => draw(p.stone, x, 30, 3));
}

function draw(ctx, width, height, shoulderLeft, shoulderRight, design, crest = 8) {
    ctx.reset();
    ctx.clearRect(0, 0, width, height);
    ctx.save();
    ctx.scale(tile, tile);
    const w = Math.ceil(width / tile);
    const h = Math.ceil(height / tile);
    const left = Math.floor(shoulderLeft / tile);
    const right = Math.ceil(shoulderRight / tile);
    // Scale each bank into the space beside the controls. The architectures
    // keep their pixel heights even on a narrow output.
    const at = f => Math.round(f < 0.38 ? left * f / 0.38
        : f > 0.62 ? right + (w - right) * (f - 0.62) / 0.38
        : left + (right - left) * (f - 0.38) / 0.24);
    const paint = (colour, x, y, span, depth = 1) => {
        if (span <= 0 || depth <= 0) return;
        ctx.fillStyle = colour;
        ctx.fillRect(x, y, span, depth);
    };
    const g = { w, h, left, right, top: Math.round(crest / tile), at, draw: paint };
    if (design === "floodgate-market") {
        g.p = schemes.river;
        river(g);
    } else if (design === "buried-keep") {
        g.p = schemes.hollow;
        hollow(g);
    } else {
        g.p = schemes.canopy;
        canopy(g);
    }
    ctx.restore();
}
