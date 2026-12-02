// Along coordinates start at the leading edge, depth starts at the screen edge.
// Signed corners describe outer-leading, outer-trailing, inner-trailing,
// inner-leading. Positive values round a corner and negative values cut it.
function corners(shape, part) {
    switch (shape) {
    case "bevel": return [0, -12, 0, -12];
    case "notch": return [0, 0, -11, -11];
    case "orbit": return [28, 28, 28, 28];
    case "split": return part === "end" ? [24, 5, 5, 24] : [5, 24, 24, 5];
    case "spine": return [0, 0, 13, 13];
    default: return [0, 0, 0, 0];
    }
}

function outline(width, height, vertical, corners, inset, omitOuterEdge) {
    const length = (vertical ? height : width) - 2 * inset;
    const depth = (vertical ? width : height) - 2 * inset;
    if (length <= 0 || depth <= 0)
        return "";

    const [a, b, c, d] = corners.map(value => Math.min(Math.abs(value), length / 2, depth / 2));
    function point(along, across) {
        return vertical ? (width - inset - across) + " " + (along + inset)
                        : (along + inset) + " " + (across + inset);
    }
    function turn(index, corner, end) {
        return corners[index] > 0 ? " Q " + corner + " " + end : " L " + end;
    }

    let path = omitOuterEdge ? "M " + point(length - b, 0)
        : "M " + point(a, 0) + " L " + point(length - b, 0);
    path += turn(1, point(length, 0), point(length, b))
        + " L " + point(length, depth - c)
        + turn(2, point(length, depth), point(length - c, depth))
        + " L " + point(d, depth)
        + turn(3, point(0, depth), point(0, depth - d))
        + " L " + point(0, a)
        + turn(0, point(0, 0), point(a, 0));
    return path + (omitOuterEdge ? "" : " Z");
}

function plates(shape, length, baseDepth, extraDepth, zones, pad, gap) {
    if (length <= 0)
        return [];
    const start = zones[0];
    const center = zones[1];
    const end = zones[2];
    function plate(part, first, last, depth) {
        return { part, first, last, depth, corners: corners(shape, part) };
    }

    if (shape === "bevel" || shape === "spine")
        return [plate("full", 0, length, baseDepth)];

    if (shape === "split") {
        const leadingLast = Math.max(start.last, center.last) + pad;
        if (end.last <= end.first)
            return [plate("start", 0, length, baseDepth)];
        if (start.last <= start.first && center.last <= center.first)
            return [plate("end", Math.min(length * 0.74, end.first - pad), length, baseDepth)];
        const trail = Math.min(end.first - pad, Math.max(length * 0.74, leadingLast + gap));
        const lead = Math.min(trail - gap, Math.max(length * 0.61, leadingLast));
        return [plate("start", 0, lead, baseDepth), plate("end", trail, length, baseDepth)];
    }

    const visible = zones.filter(zone => zone.last > zone.first);
    return visible.map((zone, index) => {
        const next = visible[index + 1];
        const previous = visible[index - 1];
        const startBound = previous ? (previous.last + zone.first + gap) / 2 : 0;
        const endBound = next ? (zone.last + next.first - gap) / 2 : length;
        return plate(zone.part, Math.max(startBound, zone.first - pad), Math.min(endBound, zone.last + pad),
            baseDepth + (zone.part === "center" ? extraDepth : 0));
    });
}

function at(plates, position) {
    return plates.find(plate => position >= plate.first && position <= plate.last);
}
