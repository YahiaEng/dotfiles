import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const source = new URL("../../../../../quickshell/.config/quickshell/modules/bar/barshape.js", import.meta.url);
const shapes = runInNewContext(readFileSync(source, "utf8") + "\n;({ corners, outline, plates, at })");
const presets = ["bevel", "notch", "orbit", "split", "spine"];
const pad = 16;
const gap = 4;

function assertZonesFit(preset, length, zones) {
    const plates = shapes.plates(preset, length, 46, 24, zones, pad, gap);
    for (const zone of zones.filter(zone => zone.last > zone.first)) {
        const plate = shapes.at(plates, (zone.first + zone.last) / 2);
        assert.ok(plate, `${preset} has no plate for the ${zone.part} zone`);
        assert.ok(plate.first <= zone.first - pad && plate.last >= zone.last + pad,
            `${preset} cuts into the ${zone.part} zone or its padding`);
    }
    for (let index = 1; index < plates.length; index++) {
        assert.ok(plates[index].first - plates[index - 1].last >= gap,
            `${preset} must leave a click-through gap`);
    }
    return plates;
}

// The center can stretch beyond 74% when the launcher is expanded and
// the remaining zones are tight. Split still has to cover all the glyphs.
const crowdedZones = [
    { part: "start", first: 16, last: 280 },
    { part: "center", first: 316, last: 448 },
    { part: "end", first: 484, last: 514 },
];
const openZones = [
    { part: "start", first: 16, last: 272 },
    { part: "center", first: 565, last: 850 },
    { part: "end", first: 980, last: 1424 },
];

for (const preset of presets) {
    for (const [length, zones] of [[530, crowdedZones], [1440, openZones]]) {
        for (const plate of assertZonesFit(preset, length, zones)) {
            for (const vertical of [false, true]) {
                const span = plate.last - plate.first;
                const path = shapes.outline(vertical ? plate.depth : span, vertical ? span : plate.depth,
                    vertical, plate.corners, 0.5, false);
                assert.match(path, /^M .+ Z$/);
                assert.doesNotMatch(path, /NaN|Infinity|undefined/);
            }
        }
    }
}
const notched = shapes.plates("notch", 1440, 46, 24, openZones, pad, gap);
assert.equal(notched[1].depth, 70);
assert.equal(notched[0].depth, notched[2].depth);
assert.equal(String(notched[0].corners), String(notched[1].corners));
assert.equal(String(notched[1].corners), String(notched[2].corners));

const attached = shapes.outline(320, 200, false, shapes.corners("spine", "full"), 0.5, true);
assert.match(attached, /^M 319\.5 0\.5/);
assert.ok(!attached.endsWith(" Z"), "Spine's outward edge stays open at the join");

console.log("Bar shape paths and workspace clearance passed.");
