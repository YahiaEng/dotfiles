// Logical pixels. The two vertical edges share one reading order.
function metrics(shape, vertical, width, height, frame) {
    const tight = vertical ? width < 900 : height < 650;
    const slim = frame === "slim" || (frame === "auto" && Math.min(width, height) < 900);
    const depth = {
        spine: slim ? 44 : 60,
        folio: vertical ? (tight ? 48 : 72) : 36,
        mosaic: vertical ? (tight ? 54 : 58) : (tight ? 44 : 50),
        cove: vertical ? 52 : (tight ? 42 : 44),
        console: vertical ? (tight ? 56 : 64) : (tight ? 43 : 48)
    }[shape];
    return {depth:depth ?? 0, rim: slim ? 4 : 10, radius: slim ? 18 : 25, tight};
}

// Reserve the star, clock and overflow before distributing space to workspaces.
// Compact layouts drop labels and secondary controls before reducing hit areas.
function layout(shape, vertical, length, ids, active, available, current) {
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
    const icons = cove ? [] : consoleBar ? ["resources"] : ["audio", "wifi", "notifications", "bluetooth", "tray", "media"];
    for (const id of icons) {
        const size = consoleBar ? (vertical ? 63 : 108) : 32;
        if (length >= 710 && free() > minRun() + size + gap + 70 && available.includes(id))
            tail.splice(split, 0, {id, size});
    }
    const ideal = vertical ? (mosaic ? 65 : folio ? 53 : consoleBar ? 39 : 51)
        : (mosaic ? 98 : folio ? 112 : consoleBar ? 48 : 54);
    const bonus = spine && !short && slots.includes(active) ? (vertical ? 33 : 68) : 0;
    const more = Math.min(bonus, Math.max(0, free() - minRun()));
    const unit = Math.min(ideal, Math.floor((free() - more) / Math.max(1, slots.length)) - gap);
    const keys = slots.map(n => ({id:"ws", number:n, size:unit + (n === active ? more : 0)}));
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
    if (spine && current && right - end >= 210)
        items.push({id:"focus", at:Math.round((right + end - 152) / 2), size:152});
    return {items, start, end, right, last:pos-gap};
}
