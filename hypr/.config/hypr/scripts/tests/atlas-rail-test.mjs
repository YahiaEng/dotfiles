import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const source = new URL("../../../../../quickshell/.config/quickshell/modules/bar/rail.js", import.meta.url);
const { layout, metrics, leadingInset, menuPosition } = runInNewContext(readFileSync(source, "utf8") + "\n;({ layout, metrics, leadingInset, menuPosition })");
const enabled = ["launcher", "readout", "handle", "ai", "controls", "clock", "audio", "wifi", "notifications", "bluetooth", "tray", "media", "resources", "battery"];
// All targets keep their positions when selection changes. On a short
// bar, a visible slot can represent a different workspace to keep focus in view.
const positions = cells => cells.map(({id,at,size}) => [id,at,size]);
const workspaces = [1,2,3,4,5,6,7,8,9];
let checks = 0;
for (const shape of ["spine","folio","mosaic","cove","console"]) {
    for (const vertical of [false,true]) {
        for (const length of [300,320,365,414,415,480,519,520,600,640,709,710,720,810,811,900,1080,1200,1440,1920,2160]) {
            for (const ids of [workspaces.slice(0,6), workspaces, []]) {
                for (const active of [1,6,9,10]) {
                    for (const features of [enabled, enabled.filter(id => id !== "battery"), enabled.filter(id => id !== "launcher" && id !== "clock")]) {
                        const { items } = layout(shape,vertical,length,ids,active,features,true);
                        const context = JSON.stringify({shape,vertical,length,active,items});
                        assert.equal(items.filter(item => item.id === "ai").length, 1, context);
                        if (shape !== "cove" && ids.includes(active))
                            assert.ok(items.some(item => item.number === active), context);
                        if (shape === "spine") {
                            const reference = layout(shape,vertical,length,ids,10,features,true);
                            assert.deepEqual(positions(items),positions(reference.items),context);
                        }
                        const battery = items.find(item => item.id === "battery");
                        if (!features.includes("battery")) assert.equal(battery, undefined, context);
                        else if (length >= 710) assert.ok(battery, context);
                        if (battery) assert.ok([32, vertical ? 43 : 74].includes(battery.size), context);
                        const title = items.find(item => item.id === "focus");
                        if (shape === "spine" && length >= 1200) assert.ok(title, context);
                        if (title) {
                            assert.equal(title.at + title.size / 2, length / 2, context);
                            assert.ok(title.size >= 72 && title.size <= 152, context);
                        }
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
// Super tap and app search share the leading edge. Dashboard and
// inbox share the trailing edge, regardless of their different extents.
for (const shape of ["mosaic", "folio", "console", "cove"]) {
    for (const edge of ["horizontal", "left", "right"]) {
        const vertical = edge !== "horizontal";
        for (const [width, height] of [[1440,900], [900,1440], [640,480]]) {
            const length = vertical ? height : width;
            const plan = layout(shape,vertical,length,workspaces.slice(0,6),2,enabled,true);
            const inset = ["mosaic","console"].includes(shape) ? 4 : 0;
            const start = shape === "folio" ? 0 : plan.start - (shape === "cove" ? 12 : 5);
            const end = shape === "folio" ? length : plan.last + (shape === "cove" ? 12 : 5);
            const {depth} = metrics(shape,vertical,width,height);
            const gap = shape === "folio" ? 0 : 8 - inset;
            for (const reserved of [true,false]) {
                const aw = width - (reserved && vertical ? depth : 0);
                const ah = height - (reserved && !vertical ? depth : 0);
                for (const [launcher, pw, ph] of [[true,640,444],[true,640,360],[false,808,738],[false,430,610]]) {
                    const w = Math.min(pw,aw-8), h = Math.min(ph,ah-8);
                    const {x,y} = menuPosition(shape,vertical,edge==="left",launcher,start,end,inset,
                        reserved ? 0 : depth,w,h,aw,ah);
                    assert.ok(x >= 0 && y >= 0 && x+w <= aw && y+h <= ah);
                    const at = vertical ? y : x;
                    const size = vertical ? h : w;
                    if (shape === "cove") assert.ok(Math.abs(at+size/2-length/2) <= 1);
                    else if (size <= end-start) assert.equal(launcher ? at : at+size, launcher ? start : end);
                    const distance = vertical ? (edge==="left" ? x : aw-x-w) : (shape==="mosaic" ? ah-y-h : y);
                    assert.equal(distance, Math.min(vertical ? aw-w : ah-h, gap + (reserved ? 0 : depth)));
                }
            }
        }
    }
}
// Rotating the bar can leave just the trailing strip ahead of the bar
// in the compositor's placement order. Its size alone is ambiguous.
for (const [length,across] of [[1200,1920],[1920,1200]]) {
    for (const leading of [0,8]) {
        for (const trailing of [0,8]) {
            for (const opposite of [0,8]) {
                const span = across - opposite - (leading ? 0 : 55);
                assert.equal(leadingInset(length,length-leading-trailing,across,span,8),leading);
            }
        }
    }
}
// Asymmetric frame reservations, odd output dimensions and unequal control
// groups must leave the title at the same physical position on screen.
for (const vertical of [false,true]) {
    for (const [length,start,end] of [[1080,7,0],[1201,0,8],[1920,8,8],[1920,0,0]]) {
        for (const available of [enabled, ["launcher","ai","controls"]]) {
            const midpoint = length / 2 - start;
            const plan = layout("spine",vertical,length-start-end,workspaces,2,available,true,midpoint);
            const title = plan.items.find(item => item.id === "focus");
            assert.ok(title);
            assert.equal(start + title.at + title.size / 2, length / 2);
            assert.ok(title.at - plan.end >= 12 && plan.right - title.at - title.size >= 12);
        }
    }
}
const flow = runInNewContext(readFileSync(new URL("spine.js",source),"utf8") +
    "\n;({hit, sameGroup, axis, target, advance, spatial, origin, flex, spring, blend})");
for (const vertical of [false,true]) {
    const length = vertical ? 1184 : 1904;
    const {items,right} = layout("spine",vertical,length,workspaces.slice(0,6),2,enabled,true);
    const cell = id => items.find(i=>i.id === id);
    const center = item => item.at + item.size/2;
    const hit = point => flow.hit(items,point);
    const title = cell("focus"), first = cell("media"), last = cell("clock");
    assert.equal(hit(center(title)), title);
    assert.equal(hit(center(cell("ws"))), null);
    assert.equal(hit(center(cell("ai"))), null);
    assert.equal(hit((title.at + title.size + right)/2), null);
    assert.equal(hit(-1),null);
    assert.equal(hit(length),null);
    // Gutters never turn the mark off during a sweep. A fresh entry and
    // switching groups must never animate from a fallback or stale cell.
    for (let p = right; p < last.at + last.size; p++) assert.ok(hit(p));
    assert.equal(flow.sameGroup(null,first,right),false);
    assert.equal(flow.sameGroup(first,null,right),false);
    assert.equal(flow.sameGroup(title,first,right),false);
    assert.equal(flow.sameGroup(last,title,right),false);
    assert.equal(flow.sameGroup(first,last,right),true);
    assert.equal(flow.sameGroup(last,first,right),true);
    assert.equal(flow.origin(center(last),328,length,8,22),length-8-328);
    assert.equal(flow.origin(21,328,length,8,22),8);
    assert.equal(flow.origin(length/2,328,length,8,22),length/2-164);
}
for (const fps of [30,60,144]) {
    const axis = flow.axis(180), spring = flow.spring();
    flow.target(axis,720,false);
    for (let i=0; i<fps/12; i++) flow.advance(axis,2/fps,flow.spatial);
    assert.ok(axis.value > 180 && axis.value < 720);
    const before = axis.value;
    flow.target(axis,110,false);
    assert.equal(axis.value,before);
    let mix = 0;
    for (let i=0; i<=fps*2; ++i) {
        flow.advance(axis,2/fps,flow.spatial);
        flow.flex(spring,1/fps,axis.speed,i < fps/5 ? 1500 : 0,true);
        assert.ok(spring.delta.every(v=>Number.isFinite(v) && Math.abs(v)<0.5));
        if (i===0) assert.ok(spring.delta[2] !== 0);
        const next = flow.blend(i/fps);
        assert.ok(next >= mix && next <= 1);
        mix = next;
    }
    assert.equal(mix,1);
    assert.equal(axis.value,110);
    assert.ok(spring.delta.every(v=>v===0));
    flow.target(axis,400,true);
    assert.equal(axis.value,400);
    assert.equal(axis.speed,0);
}
console.log("Atlas bar layouts checked", checks, "plus sizing, menu placement, hover and interrupted drawer motion");
