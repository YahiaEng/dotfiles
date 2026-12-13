.pragma library

const poseFrameMs = 80;
const roamingTickMs = 120;
const windupMs = 480;
const lungeMs = 240;
const recoveryMs = 720;
const stunMs = 320;
const respawnMs = 2800;

const mobs = [
    {
        name: "Briar sentinel", health: 3, speed: 24, charge: 82, gait: "stride",
        colours: { o: "#142923", d: "#365344", m: "#6f834b", h: "#b0b869", e: "#ff766e", g: "#cfa26e", s: "#769c70" },
        frames: [[
            ".....o...o........", "....oso.oso.......", ".....ososo........",
            "......ohho........", ".....ommoho.....o.", ".....omeodo....oso",
            "......oddo....osso", "......ogoo....oso.", "....oommmdoo..oo..",
            "...odmdmomdgogo...", "...odommdoodgo....", "..odo.odmmo.o.....",
            "..oo..omddo.......", ".....odoodo.......", ".....oo.odo.......",
            "....ogoo.ogoo.....", "....oooo.ooooo...."
        ]]
    },
    {
        name: "Dune scorpion", health: 2, speed: 31, charge: 108, gait: "scuttle",
        colours: { o: "#352430", d: "#924b42", m: "#c87143", h: "#f4aa67", e: "#ff766e", g: "#fbd396" },
        frames: [[
            "....oooo.............", "...odggho............", "..ohdooho............",
            "..omo..oo............", "..odo................", "...odo............oo.",
            "....odooo........oho.", ".....odhmooooo..odh.o",
            "......omdhmmmdoodmdoo", "....oodmhoemmmdodddo.",
            "...odooodddddodooo...", "..oo..oo.o..oo.oo...."
        ]]
    },
    {
        name: "Vault bat", health: 2, speed: 29, charge: 134, gait: "fly",
        colours: { o: "#231d34", d: "#4e355f", m: "#79518c", h: "#b77ca8", e: "#ff766e", g: "#ecd8ca" },
        frames: [[
            "oo.................oo", "oho...............oho",
            "omho...oo...oo...ohmo", "odmho..oho.oho..ohmdo",
            "oodmhooohhhoooohmdooo", ".oodmoodmmmdoodmdoo..",
            "...oooodmemooodoo....", "......odmemdo.........",
            "......odgggdo........", ".......oddo..........",
            "........oo..........."
        ], [
            ".......oo...oo.......", "......ohho.oho.......",
            "......oommmoo........", "....oooodmmdoooo.....",
            "..oomooodmemooodoo...", ".ohmdddodmemdoddmho..",
            "ohmdoododgggdodoodho.", "omoooo.ooddo.oooomo..",
            "oo.....o.oo.o.....oo.", "o..................o."
        ]]
    },
    {
        name: "Frost golem", health: 4, speed: 17, charge: 60, gait: "stomp",
        colours: { o: "#233647", d: "#465b76", m: "#6985a0", h: "#a7c6cc", e: "#ff766e", g: "#cadfe0", s: "#6ee1e0" },
        frames: [[
            ".......ooooo.......", "......oghhho.......", "......ogmhmo.......",
            "......omemos.......", "...oooomdddoooo....", "..oghhooooodhho....",
            ".oghhmodhmmodhmo...", ".oghmoodmmooddmo...", ".omddoohssoodmdo...",
            "..ooodmmhsmoohoo...", "....odmmmmddo......", "....ooooooood......",
            "....oghoomho.......", "...ogmoodmdo.......", "...ohmoodmdo.......",
            "..omddoodddoo......", "..ooooooooooo......"
        ]]
    }
];

function drawSprite(ctx, size, mob, frame) {
    ctx.clearRect(0, 0, size, size);
    const offset = Math.floor(size / 2 - frame[0].length);
    const top = size - frame.length * 2;
    for (let y = 0; y < frame.length; y++) {
        const row = frame[y];
        for (let x = 0; x < row.length; x++) {
            const pixel = row[x];
            if (pixel === ".") continue;
            ctx.fillStyle = mob.colours[pixel];
            ctx.fillRect(offset + 2 * x, top + 2 * y, 2, 2);
        }
    }
}

function drawSwipe(ctx) {
    ctx.clearRect(0, 0, 16, 16);
    ctx.fillStyle = "#e98160";
    ctx.fillRect(12, 0, 4, 4);
    ctx.fillRect(10, 4, 4, 4);
    ctx.fillRect(6, 8, 6, 4);
    ctx.fillRect(0, 12, 8, 2);
    ctx.fillStyle = "#fff0b9";
    ctx.fillRect(12, 2, 2, 4);
    ctx.fillRect(8, 6, 4, 4);
    ctx.fillRect(2, 10, 6, 2);
}
