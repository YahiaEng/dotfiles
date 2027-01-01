// Use logical screen dimensions, never the usable area or current workspace
// count. Reserving space or opening a window must not resize the bar again.
function metrics(shape, vertical, width, height, frame) {
    const length = Math.max(1, vertical ? height : width);
    const across = Math.max(1, vertical ? width : height);
    // Allow full-size controls at 1440 px. Short edges and shallow work
    // areas independently limit padding, including short vertical Folio.
    const room = Math.max(0, Math.min(1, (length - 710) / 730, (across - 720) / 720));
    const fit = (min, max) => Math.round(min + (max - min) * room);
    if (shape === "spine") {
        // Try the largest whole-pixel bar that fits. Count the rim on
        // all three other edges, preserving the Slim minimum on tiny outputs.
        const fixed = frame === "slim" || frame === "exact";
        let step = fixed ? (frame === "slim" ? 0 : 16) : fit(0, 16);
        for (;; step--) {
            const depth = 44 + step;
            const rim = 4 + Math.round(6 * step / 16);
            const usable = (length - 2 * rim) * (across - depth - rim);
            if (fixed || step === 0 || usable >= 0.94 * length * across)
                return {depth, rim, radius: 18 + Math.round(7 * step / 16)};
        }
    }
    const depth = {
        folio: vertical ? fit(48, 72) : fit(32, 36),
        mosaic: vertical ? fit(54, 58) : fit(44, 50),
        cove: vertical ? fit(48, 52) : fit(42, 44),
        console: vertical ? fit(56, 64) : fit(43, 48)
    }[shape];
    return {depth:depth ?? 0, rim:0, radius:0, tight:room < 0.5};
}

// Only a strip placed before the bar spans the full cross axis (less
// at most the opposite rim). A missing rim may be at either end.
function leadingInset(length, run, across, leadingSpan, rim) {
    if (run >= length || !run) return 0;
    return length - run > rim || leadingSpan >= across - rim ? rim : 0;
}

// Reserve the star, clock and overflow before distributing space to workspaces.
// Compact layouts drop labels and secondary controls before reducing hit areas.
function layout(shape, vertical, length, ids, active, available, current, midpoint = length / 2) {
    const folio = shape === "folio", mosaic = shape === "mosaic", consoleBar = shape === "console";
    const cove = shape === "cove", spine = shape === "spine";
    const gap = folio ? 0 : length < 520 ? 2 : 5;
    const pad = folio ? 0 : length < 415 ? 4 : 10;
    const lead = [], tail = [];
    function add(list, id, size) {
        if (available.includes(id)) list.push({id, size});
    }
    const short = length < 520;
    const home = short ? 26 : folio && !vertical && length >= 1120 ? 93 : 38;
    add(lead, "launcher", home);
    if (consoleBar && length > 810) add(lead, "readout", vertical ? 48 : 86);
    if (cove) add(lead, "handle", vertical ? 87 : short ? 95 : 132);
    add(tail, "ai", short ? 27 : 36);
    const split = tail.length;
    const clock = vertical ? consoleBar ? 54 : 46 : consoleBar ? 87 : short ? 53 : 74;
    add(tail, "controls", short ? 27 : 34);
    add(tail, "clock", clock);
    function total(items) {
        return items.reduce((sum, item) => sum + item.size + gap, 0);
    }
    const extra = consoleBar ? 20 : 0;
    const free = () => length - 2*pad - total(lead) - total(tail) + gap - extra;
    const slots = cove ? [] : ids.slice();
    const minKey = short ? 26 : vertical ? 39 : 38;
    const minRun = () => slots.length * (minKey + gap);
    while (slots.length > 1 && free() < minRun()) {
        slots.splice(slots[slots.length - 1] === active ? slots.length - 2 : slots.length - 1, 1);
    }
    if (cove && free() < 0) lead.find(item => item.id === "handle").size += free();
    // Give the level indicator priority over optional status entries. Never
    // change its reservation when the charge or the number of digits changes.
    if (available.includes("battery")) {
        const full = vertical ? 43 : 74;
        const size = length >= (vertical ? 1000 : 1100) && free() >= minRun() + full + gap + 70 ? full : 32;
        if (free() >= minRun() + size + gap)
            tail.splice(split, 0, {id:"battery", size});
    }
    const icons = cove ? [] : consoleBar ? ["resources"] : ["audio", "wifi", "notifications", "bluetooth", "tray", "media"];
    for (const id of icons) {
        const size = consoleBar ? (vertical ? 63 : 108) : 32;
        if (length >= 710 && free() > minRun() + size + gap + 70 && available.includes(id))
            tail.splice(split, 0, {id, size});
    }
    const ideal = vertical ? (mosaic ? 65 : folio ? 53 : consoleBar ? 39 : 51)
        : (mosaic ? 98 : folio ? 112 : consoleBar ? 48 : 54);
    // Keep a 72 px title target and 12 px of clearance on both sides
    // when the workspaces still fit at their minimum hit size.
    const titleMargin = 12, minTitle = 72;
    const beforeTitle = midpoint - minTitle / 2 - titleMargin - pad - total(lead) - total(tail.slice(0, split)) + gap;
    const afterTitle = length - pad - total(tail.slice(split)) + gap - midpoint;
    const keepTitle = spine && current && beforeTitle >= minRun() && afterTitle >= minTitle / 2 + titleMargin;
    const run = keepTitle ? Math.min(free(), beforeTitle) : free();
    // Selection moves the underline without shifting neighboring targets.
    const unit = Math.min(ideal, Math.floor(run / Math.max(1, slots.length)) - gap);
    const keys = slots.map(n => ({id:"ws", number:n, size:unit}));
    const first = lead.concat(keys, tail.slice(0, split)), last = tail.slice(split);
    const span = total(first) + total(last) - gap;
    const centered = mosaic || cove;
    let pos = centered ? Math.floor((length - span) / 2) : pad;
    const start = pos;
    function place(item) {
        item.at = pos;
        pos += item.size + gap;
    }
    first.forEach(place);
    const end = pos - gap;
    if (!centered) pos = length - pad - total(last) + gap;
    const right = pos;
    last.forEach(place);
    const items = first.concat(last);
    if (keepTitle) {
        const half = Math.min(76, midpoint - end - titleMargin, right - midpoint - titleMargin);
        items.push({id:"focus", at:midpoint - half, size:2 * half});
    }
    return {items, start, end, right, last:pos-gap};
}

// Align the home menus to the beginning and system panels to the end.
// Cove has a single center. Rotate these rules for either side rail.
function menuPosition(shape, vertical, onLeft, launcher, start, end, inset, unreserved, w, h, areaWidth, areaHeight) {
    const size = vertical ? h : w;
    const run = vertical ? areaHeight : areaWidth;
    const room = Math.max(0, vertical ? areaWidth - w : areaHeight - h);
    const origin = shape === "cove" ? (start + end - size) / 2 : launcher ? start : end - size;
    const along = Math.max(0, Math.min(run - size, Math.round(origin)));
    // Folio is flush. The floating bands already contribute part of the gap.
    const gap = shape === "folio" ? 0 : Math.max(0, 8 - inset);
    const offset = Math.min(room, unreserved + gap);
    const cross = (vertical ? onLeft : shape !== "mosaic") ? offset : room - offset;
    return vertical ? {x:cross, y:along} : {x:along, y:cross};
}
