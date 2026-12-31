import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const source = new URL("../../../../../quickshell/.config/quickshell/modules/bar/rail.js", import.meta.url);
const { layout, metrics } = runInNewContext(readFileSync(source, "utf8") + "\n;({ layout, metrics })");
const enabled = ["launcher", "readout", "handle", "ai", "controls", "clock", "audio", "wifi", "notifications", "bluetooth", "tray", "media", "resources"];
const workspaces = [1,2,3,4,5,6,7,8,9];
let checks = 0;
for (const shape of ["spine","folio","mosaic","cove","console"]) {
    for (const vertical of [false,true]) {
        for (const length of [300,320,365,414,415,480,519,520,600,640,709,710,720,810,811,900,1080,1200,1440,1920,2160]) {
            for (const ids of [workspaces.slice(0,6), workspaces, []]) {
                for (const active of [1,6,9,10]) {
                    for (const features of [enabled, enabled.filter(id => id !== "launcher" && id !== "clock")]) {
                        const { items } = layout(shape,vertical,length,ids,active,features,true);
                        const context = JSON.stringify({shape,vertical,length,active,items});
                        assert.equal(items.filter(item => item.id === "ai").length, 1, context);
                        if (shape !== "cove" && ids.includes(active))
                            assert.ok(items.some(item => item.number === active), context);
                        let end = 0;
                        for (const cell of items.sort((a,b) => a.at-b.at)) {
                            assert.ok(cell.at >= end && cell.size >= 24, context);
                            end = cell.at + cell.size;
                            assert.ok(end <= length, context);
                        }
                        checks++;
                    }
                }
            }
        }
        // A monitor's logical geometry is independent of its scale and of
        // the workspaces drawn on it. Sweep each axis past the old thresholds.
        for (const resizeLength of [false, true]) {
            let previous;
            const depths = new Set();
            for (let size = 300; size <= 2160; size++) {
                const length = resizeLength ? size : 1920;
                const across = resizeLength ? 1920 : size;
                const [w,h] = vertical ? [across,length] : [length,across];
                const {depth,rim} = metrics(shape,vertical,w,h,"auto");
                assert.ok(Number.isInteger(depth) && depth >= 32 && depth <= (vertical ? 72 : 60));
                if (previous) {
                    assert.ok(depth >= previous.depth && depth <= previous.depth + 1);
                    assert.ok(rim >= previous.rim && rim <= previous.rim + 1);
                }
                previous = {depth,rim};
                depths.add(depth);
                if (shape === "folio" && vertical && length < 710) assert.equal(depth,48);
                if (shape !== "spine") continue;
                assert.ok(depth >= 44 && depth <= 60 && rim >= 4 && rim <= 10);
                const usable = (length - 2*rim) * (across - depth - rim);
                const slim = (length - 8) * (across - 48);
                assert.ok(usable >= Math.min(slim, 0.94 * length * across));
                if (length >= 1440 && across >= 1440) assert.equal(depth,60);
                for (const [mode,bar,edge] of [["slim",44,4],["exact",60,10]]) {
                    const fixed = metrics(shape,vertical,w,h,mode);
                    assert.equal(fixed.depth,bar);
                    assert.equal(fixed.rim,edge);
                }
            }
            assert.ok(depths.size >= 3, shape + " must have intermediate thicknesses");
        }
    }
}
console.log("Atlas bar layouts checked", checks, "and continuous sizing sweeps on both axes");
