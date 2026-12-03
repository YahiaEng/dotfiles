import QtQuick

Canvas {
    id: rain
    required property bool terrain
    required property bool moving
    implicitHeight: 130
    property int step: 0
    readonly property string alphabet: "01:;/<>+*ABCDEF0123456789"
    Timer {
        interval: 125
        running: rain.visible && rain.moving
        repeat: true
        onTriggered: { rain.step++; rain.requestPaint(); }
    }
    onAvailableChanged: if (available) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    function paintTerrain(c) {
        const horizon = height * .28;
        c.fillStyle = "#191a35"; c.fillRect(0, 0, width, height);
        c.fillStyle = "#f3b58b";
        c.beginPath(); c.arc(width * .64, horizon, height * .17, 0, Math.PI * 2); c.fill();
        const rows = 13, cols = 20;
        const shift = (step % 8) / 8;
        function point(row, col) {
            const depth = (row + shift) / rows;
            const t = (col - cols / 2) / (cols / 2);
            const x = width * (.5 + t * (.58 + depth * .85));
            const wave = Math.sin(col * .56 + (row - Math.floor(step / 8)) * .4);
            const ridge = Math.pow(Math.abs(t), 1.32) * (.48 + .28 * wave);
            return [x, horizon + height * (depth * depth - ridge * (.55 + depth * .65))];
        }
        // Draw back-to-front. Opaque faces hide the mesh behind each ridge.
        let far = Array.from({length: cols + 1}, (_,col) => point(0,col));
        for (let row = 0; row < rows; row++) {
            const near = Array.from({length: cols + 1}, (_,col) => point(row + 1,col));
            c.fillStyle = "#22213c";
            c.strokeStyle = Qt.rgba(.64, .56, .86, .32 + .54 * row / rows);
            c.lineWidth = .75;
            c.beginPath(); c.moveTo(far[0][0], far[0][1]);
            for (const [x,y] of far) c.lineTo(x,y);
            for (let col = cols; col >= 0; col--) c.lineTo(near[col][0], near[col][1]);
            c.closePath(); c.fill(); c.stroke();
            c.beginPath();
            for (let col = 1; col < cols; col++) {
                c.moveTo(far[col][0], far[col][1]); c.lineTo(near[col][0], near[col][1]);
            }
            c.stroke();
            far = near;
        }
    }
    onPaint: {
        const c = getContext("2d");
        c.reset();
        if (terrain) { paintTerrain(c); return; }
        c.fillStyle = "#071814"; c.fillRect(0, 0, width, height);
        c.font = "11px monospace";
        const rows = Math.ceil(height / 12);
        const inks = ["#d3ffe6", "#83efb1", "#52c98c", "#3b9b70", "#287b58", "#1e6045", "#154530"];
        for (let col = 0; col < width / 10; col++) {
            const seed = (col + 17) * (col + 9);
            const head = (Math.floor(step / (1 + seed % 3)) + seed) % (rows + 8);
            for (let trail = 0; trail < inks.length; trail++) {
                const row = head - trail;
                if (row < 0 || row >= rows) continue;
                c.fillStyle = inks[trail];
                const index = (seed + row * 17 + Math.floor((step + seed) / 7)) % alphabet.length;
                c.fillText(alphabet[index], 2 + col * 10, 10 + row * 12);
            }
        }
    }
}
