// Mide los fotogramas de cada apertura (solo escribe en el registro)
import Quickshell.Io
import QtQuick
FrameAnimation {
    id: m
    property string nombre: ""; property var t: []; property real t0: 0; property real primera: 0; property int limite: 500
    // causa de los tirones: esperas por la CPU (ms del hilo principal del panel) y paginas que hubo que releer del disco
    property FileView fcpu: FileView { path: "/proc/self/schedstat"; blockLoading: true; printErrors: false }; property FileView fyo: FileView { path: "/proc/self/stat"; blockLoading: true; printErrors: false }
    property var antes: [0, 0]; function causa() { fcpu.reload(); fyo.reload(); const a = fcpu.text().split(" "), b = fyo.text().split(") ")[1]; return [a.length > 1 ? a[1] / 1e6 : 0, b ? +b.split(" ")[9] : 0] }
    function empieza() { antes = causa(); t = []; t0 = Date.now(); primera = 0; running = true }
    onTriggered: { if (!primera) primera = Date.now() - t0; t.push(frameTime * 1000); if (Date.now() - t0 > limite) { running = false
        const o = t.slice(1).sort((a, b) => a - b); if (!o.length) return; console.info("MEDIDA " + nombre + ": 1er fotograma " + Math.round(primera) + " ms, " + o.length + " en " + limite + " ms, a " + t0 + ", medio " + (o.reduce((a, b) => a + b, 0) / o.length).toFixed(1) + ", p95 " + o[Math.floor(o.length * .95)].toFixed(1) + ", peor " + o[o.length - 1].toFixed(1) + (o[o.length - 1] > 25 ? " (en el " + t.slice(1).map((x, i) => x > 25 ? (i + 1) + ":" + Math.round(x) : "").filter(x => x).join(" ") + ")" : "") + (() => { const c = m.causa(); return ", espera " + Math.round(c[0] - m.antes[0]) + ", disco " + (c[1] - m.antes[1]) })()) } }
}
