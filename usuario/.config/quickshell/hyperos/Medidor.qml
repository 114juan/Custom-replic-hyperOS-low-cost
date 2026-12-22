// Mide los fotogramas de cada apertura (solo escribe en el registro)
import QtQuick
FrameAnimation {
    id: m
    property string nombre: ""; property var t: []; property real t0: 0; property real primera: 0; property int limite: 500
    function empieza() { t = []; t0 = Date.now(); primera = 0; running = true }
    onTriggered: { if (!primera) primera = Date.now() - t0; t.push(frameTime * 1000); if (Date.now() - t0 > limite) { running = false
        const o = t.slice(1).sort((a, b) => a - b); if (!o.length) return; console.info("MEDIDA " + nombre + ": 1er fotograma " + Math.round(primera) + " ms, " + o.length + " en " + limite + " ms, a " + t0 + ", medio " + (o.reduce((a, b) => a + b, 0) / o.length).toFixed(1) + ", p95 " + o[Math.floor(o.length * .95)].toFixed(1) + ", peor " + o[o.length - 1].toFixed(1) + (o[o.length - 1] > 25 ? " (en el " + t.slice(1).map((x, i) => x > 25 ? (i + 1) + ":" + Math.round(x) : "").filter(x => x).join(" ") + ")" : "")) } }
}
