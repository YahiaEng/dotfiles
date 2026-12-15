import QtQuick
import "dashboard"
import "home-icons.js" as Art

Item {
    id: icon
    required property string glyph
    readonly property var artwork: Art.find(glyph)
    readonly property color swatch: {
        const colors = ["#91a7a3", "#b3a196", "#9ea9bf", "#aa9db3", "#bdb18e", "#9fac8e"];
        return colors[(glyph.charCodeAt(0) || 0) % colors.length];
    }
    onGlyphChanged: drawing.requestPaint()

    Canvas {
        id: drawing
        visible: !!icon.artwork
        anchors.fill: parent
        canvasSize: Qt.size(18, 18)
        smooth: false
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!icon.artwork) return;
            const scale = canvasSize.width / 24;
            ctx.scale(scale, scale);
            ctx.lineWidth = 1.6;
            ctx.strokeStyle = "#3a3c37";
            ctx.fillStyle = icon.artwork[0];
            function trace(points, fill) {
                ctx.beginPath();
                ctx.moveTo(points[0], points[1]);
                for (let i = 2; i < points.length; i += 2) ctx.lineTo(points[i], points[i + 1]);
                if (fill) { ctx.closePath(); ctx.fill(); }
                ctx.stroke();
            }
            for (const path of icon.artwork[1]) {
                trace(path, true);
                const first = path[0], second = path[1];
                ctx.beginPath();
                ctx.moveTo(first + .8, second + 1.25);
                ctx.lineTo(first + 4.5, second + 1.25);
                ctx.strokeStyle = "#eee5ca";
                ctx.lineWidth = .65;
                ctx.stroke();
                ctx.strokeStyle = "#3a3c37";
                ctx.lineWidth = 1.6;
            }
            for (const path of icon.artwork[2]) trace(path, false);
            if (/_off$|_disabled$|_muted$/.test(icon.glyph)) {
                ctx.strokeStyle = "#f3e1c8";
                ctx.lineWidth = 3.4;
                trace([3, 3, 21, 21], false);
                ctx.strokeStyle = "#622e32";
                ctx.lineWidth = 1.7;
                trace([3, 3, 21, 21], false);
            }
        }
    }
    Rectangle {
        visible: !icon.artwork && icon.glyph !== ""
        anchors.centerIn: parent
        width: Math.round(Math.min(icon.width, icon.height) * .86)
        height: width
        color: icon.swatch
        border.color: Colours.homeIconOutline
        Rectangle { anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 } height: 1; color: Colours.homeIconHighlight }
    }
    ShellText {
        anchors.fill: parent
        visible: !icon.artwork && icon.glyph !== ""
        symbol: icon.glyph
        font.pixelSize: Math.round(Math.min(parent.height, parent.width) * .65)
        color: Colours.homeIconInk
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
