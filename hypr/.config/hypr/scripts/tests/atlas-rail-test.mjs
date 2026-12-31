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
        for (const [width,height] of [[640,480],[720,1280],[1920,1200],[1920,1080]]) {
            const {depth,rim} = metrics(shape,vertical,width,height,"auto");
            assert.ok(depth > 0 && depth <= (vertical ? 72 : 60));
            if (shape !== "spine") continue;
            const slim = Math.min(width,height) < 900;
            assert.equal(depth,slim ? 44 : 60);
            assert.equal(rim,slim ? 4 : 10);
            assert.equal(metrics(shape,vertical,width,height,"slim").depth,44);
            assert.equal(metrics(shape,vertical,width,height,"exact").depth,60);
        }
    }
}
console.log("Atlas bar layouts checked", checks);
