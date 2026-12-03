import QtQuick
import Quickshell
import "../"

Canvas {
    id: art
    required property bool dial
    implicitHeight: dial ? 140 : 96
    property color sky: Colours.primaryContainer
    property color ridge: Colours.primary
    property color near: Colours.surfaceContainerHighest
    property color sun: Colours.tertiary
    property color ink: Colours.onSurface
    onSkyChanged: requestPaint()
    onRidgeChanged: requestPaint()
    onNearChanged: requestPaint()
    onSunChanged: requestPaint()
    onInkChanged: requestPaint()
    Loader {
        active: art.dial
        sourceComponent: SystemClock {
            precision: SystemClock.Minutes
            onDateChanged: art.requestPaint()
        }
        id: clock
        onLoaded: art.requestPaint()
    }
    onPaint: {
        const c = getContext("2d");
        c.reset();
        if (dial) {
            const r = Math.min(width, height) / 2 - 3;
            c.translate(width / 2, height / 2);
            c.fillStyle = sky; c.beginPath(); c.arc(0, 0, r, 0, 2*Math.PI); c.fill();
            for (let i = 0; i < 12; i++) {
                c.save(); c.rotate(i * Math.PI / 6); c.fillStyle = ridge;
                c.fillRect(-1, -r + 5, 2, i % 3 ? 4 : 9); c.restore();
            }
            const date = clock.item?.date || new Date();
            function hand(angle, length, weight, color) {
                c.save(); c.rotate(angle); c.strokeStyle = color; c.lineWidth = weight; c.lineCap = "round";
                c.beginPath(); c.moveTo(0, 4); c.lineTo(0, -length); c.stroke(); c.restore();
            }
            hand((date.getHours() + date.getMinutes()/60)*Math.PI/6, r*.48, 5, ink);
            hand(date.getMinutes()*Math.PI/30, r*.73, 3, ridge);
            c.fillStyle = sun; c.beginPath(); c.arc(0, 0, 4, 0, 2*Math.PI); c.fill();
        } else {
            c.fillStyle = sky; c.fillRect(0, 0, width, height);
            const radius = Math.min(width * .1, height * .15);
            c.fillStyle = sun; c.beginPath(); c.arc(width * .72, height * .29, radius, 0, 2*Math.PI); c.fill();
            c.scale(width, height);
            function mountains(points, color) {
                c.fillStyle = color; c.beginPath(); c.moveTo(0,1);
                for (const p of points) c.lineTo(p[0],p[1]);
                c.lineTo(1,1); c.closePath(); c.fill();
            }
            c.globalAlpha = .43;
            mountains([[0,.49],[.17,.28],[.32,.47],[.47,.28],[.75,.65],[.93,.32],[1,.41]], ridge);
            c.globalAlpha = 1;
            mountains([[0,.72],[.21,.39],[.32,.53],[.52,.19],[.83,.69],[1,.47]], ridge);
            mountains([[0,.68],[.16,.83],[.32,.68],[.66,.92],[.87,.66],[1,.72]], Qt.darker(near, 1.32));
        }
    }
}
