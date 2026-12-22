// Muelle de HyperOS (Folme): amortiguacion z y respuesta en segundos. Si el destino cambia a mitad de camino conserva la
// velocidad. Avanza por cuadros enteros: un tiron del equipo lo retrasa, pero no lo hace saltar. Copiado del escritorio.
import QtQuick
import "."
FrameAnimation {
    id: r
    property real meta: 0; property real val: 0
    property real z: .95; property real resp: .45; property bool vale: true
    property real vel: 0; property real fin: .0008
    function salta(x) { running = false; vel = 0; val = x }
    Component.onCompleted: salta(meta)
    onMetaChanged: { if (!vale || Tema.quieto) salta(meta); else if (!running && val !== meta) running = true }
    onTriggered: {
        const dt = Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento
        const w = 6.283185 / resp, x = val - meta, a = z * w, e = Math.exp(-a * dt)
        let nx, nv
        if (z < .999) { const d = w * Math.sqrt(1 - z * z), c = Math.cos(d * dt), s = Math.sin(d * dt) / d; nx = e * (x * c + (vel + a * x) * s); nv = e * (vel * c - (a * vel + w * w * x) * s) }
        else { const b = vel + w * x; nx = e * (x + b * dt); nv = e * (vel - w * b * dt) }
        if (Math.abs(nx) < fin && Math.abs(nv) < fin * 20) { val = meta; vel = 0; running = false; return }
        vel = nv; val = meta + nx
    }
}
