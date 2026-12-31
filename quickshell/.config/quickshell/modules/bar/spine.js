// Logical coordinates increase along the rail and into the workspace.
// Retarget from the current position and carry velocity through reversals.
const spatial = [0.38,1.21,0.22,1,1,1];

function axis(value) {
    return {value, target:value, speed:0, age:1};
}

function target(a, next, snap) {
    if (snap) {
        Object.assign(a, axis(next));
    } else if (a.target !== next) {
        a.impulse = a.age < 1 ? Math.max(-4400, Math.min(4400, a.speed - (next-a.value)*spatial[1]/spatial[0]/0.5)) : 0;
        a.start = a.value;
        a.target = next;
        a.age = 0;
    }
}

function cubic(t,a,b) {
    return 3*t*(1-t)*((1-t)*a+t*b)+t*t*t;
}

function ease(x,curve) {
    if (x <= 0 || x >= 1) return Math.max(0, Math.min(1,x));
    let lo = 0, hi = 1;
    for (let i=0; i<15; ++i) {
        const t = (lo+hi)/2;
        if (cubic(t,curve[0],curve[2]) < x) lo=t;
        else hi=t;
    }
    return cubic((lo+hi)/2,curve[1],curve[3]);
}

function advance(a, dt, curve) {
    if (a.age >= 1 || dt <= 0) return a.age < 1;
    a.age += dt;
    if (a.age >= 1) {
        target(a,a.target,true);
        return false;
    }
    const before = a.value;
    const time = a.age * 0.5;
    a.value = a.start + (a.target-a.start)*ease(a.age,curve) + a.impulse*time*Math.exp(-time/0.031);
    a.speed = (a.value-before)/(dt*0.5);
    return true;
}

function spring() {
    return {delta:[0,0,0], velocity:[0,0,0]};
}

// Stretch along motion, compress perpendicular to it. Integrate in bounded
// steps so slow software-rendered frames cannot destabilize the spring.
function flex(state, dt, along, normal, opening) {
    const speed = Math.hypot(along,normal);
    const u = speed ? along/speed : 0, v = speed ? normal/speed : 0;
    const stretch = Math.min(0.35,speed*(opening ? 0.15 : 0.1)/10000);
    const squeeze = -stretch/(1+stretch);
    const goal = [stretch*u*u+squeeze*v*v, stretch*v*v+squeeze*u*u, (stretch-squeeze)*u*v];
    const steps = Math.ceil(Math.min(0.1,dt)*120);
    const h = Math.min(0.1,dt)/Math.max(1,steps);
    let active = false;
    for (let i=0; i<3; ++i) {
        for (let j=0; j<steps; ++j) {
            state.velocity[i] = (state.velocity[i]+200*(goal[i]-state.delta[i])*h)/(1+16*h);
            state.delta[i] += state.velocity[i]*h;
        }
        if (Math.abs(state.delta[i])>0.00015 || Math.abs(state.velocity[i])>0.002) active = true;
    }
    if (!active) {
        state.delta = [0,0,0];
        state.velocity = [0,0,0];
    }
    return active;
}

function blend(t) {
    const k = Math.max(0,Math.min(1,(t-0.13)/0.87));
    const incoming = Math.pow(ease(k*2/3,[0.34,0.88,0.34,1]),1.5);
    return incoming/(incoming+Math.pow(1-ease(k,[0.34,0.8,0.34,1]),1.5));
}

function origin(center, span, length, rim, radius) {
    const pos = center-span/2;
    if (pos < rim+radius) return rim;
    if (pos+span > length-rim-radius) return length-rim-span;
    return pos;
}

// Split the narrow gutters between adjacent buttons. Empty rail space,
// the workspace strip and coordinates outside the rail have no highlight.
function hit(items, point) {
    const button = item => item.id !== "ws" && item.id !== "ai";
    for (const item of items) {
        if (!button(item)) continue;
        const end = item.at + item.size;
        if (point >= item.at && point < end) return item;
        if (point < end || point >= end + 5) continue;
        const next = items.find(other => button(other) && other.at >= end && other.at <= end + 5);
        if (next && point < next.at) return point < (end+next.at)/2 ? item : next;
    }
    return null;
}

// A fresh entrance or a jump between groups always lands at the target.
function sameGroup(previous, next, statusStart) {
    if (!previous || !next) return false;
    // Several status icons may pass between two sampled pointer positions.
    return previous.at >= statusStart && next.at >= statusStart;
}
