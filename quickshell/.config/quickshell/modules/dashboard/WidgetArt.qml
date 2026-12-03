import QtQuick
import Quickshell
import "../"

Canvas {
    id: art
    implicitHeight: 144
    onAvailableChanged: if (available) requestPaint()
    property color sky: Colours.primaryContainer
    property color ridge: Colours.primary
    property color sun: Colours.tertiary
    property color ink: Colours.onSurface
    onSkyChanged: requestPaint()
    onRidgeChanged: requestPaint()
    onSunChanged: requestPaint()
    onInkChanged: requestPaint()
    Loader {
        active: art.visible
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
        const r = Math.min(width, height) / 2 - 3;
        c.translate(width / 2, height / 2);
        c.fillStyle = sky; c.beginPath(); c.arc(0, 0, r, 0, 2*Math.PI); c.fill();
        for (let i = 0; i < 60; i++) {
            c.save(); c.rotate(i * Math.PI / 30); c.fillStyle = ridge;
            c.globalAlpha = i % 5 ? .35 : 1; c.fillRect(-1, -r + 3, i % 5 ? 1 : 2, i % 5 ? 3 : 7); c.restore();
        }
        c.textAlign = "center"; c.textBaseline = "middle"; c.font = "bold 11px monospace"; c.fillStyle = ink;
        for (let hour = 3; hour <= 12; hour += 3) {
            const angle = hour * Math.PI / 6;
            c.fillText(String(hour), Math.sin(angle)*(r-19), -Math.cos(angle)*(r-19));
        }
        const date = clock.item?.date || new Date();
        function hand(angle, length, weight, color) {
            c.save(); c.rotate(angle); c.strokeStyle = color; c.lineWidth = weight; c.lineCap = "round";
            c.beginPath(); c.moveTo(0, 4); c.lineTo(0, -length); c.stroke(); c.restore();
        }
        hand((date.getHours() + date.getMinutes()/60)*Math.PI/6, r*.48, 5, ink);
        hand(date.getMinutes()*Math.PI/30, r*.73, 3, ridge);
        c.fillStyle = sun; c.beginPath(); c.arc(0, 0, 4, 0, 2*Math.PI); c.fill();
    }
}
