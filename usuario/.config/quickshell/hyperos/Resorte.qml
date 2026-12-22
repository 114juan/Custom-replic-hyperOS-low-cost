// Muelle fisico como los de HyperOS (Folme): amortiguacion z y respuesta en segundos.
// Si el destino cambia a mitad de camino conserva la velocidad, asi que nunca frena en seco.
// Avanza por cuadros enteros de pantalla: un tiron del equipo lo retrasa, pero no lo hace saltar.
import QtQuick
FrameAnimation {
    id: r
    property real meta: 0; property real val: 0
    property real z: .95; property real entra: .45; property real sale: entra; property int retraso: 0; property int retrasoSale: 0; property bool vale: true
    property real vel: 0; property real resp: entra; property real falta: 0; property real fin: .0008
    signal llego()
    function salta(x) { running = false; vel = 0; falta = 0; val = x }
    property bool pedida: false; Component.onCompleted: if (!pedida) salta(meta)   // al nacer no se mueve por su cuenta, pero si ya se lo han pedido con va() no se cancela
    function arranca() { const sube = meta > val; resp = sube ? entra : sale; falta = sube ? retraso : retrasoSale; if (!running) running = true }
    function va(desde, hasta) { pedida = true; salta(desde); if (meta === hasta) arranca(); else meta = hasta }   // empieza de nuevo aunque el destino sea el mismo
    onMetaChanged: { if (!vale) salta(meta); else arranca() }
    onTriggered: {
        const dt = Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento
        if (falta > 0) { falta -= dt * 1000; if (vel === 0) return }
        const w = 6.283185 / resp, x = val - meta, a = z * w, e = Math.exp(-a * dt)
        let nx, nv
        if (z < .999) { const d = w * Math.sqrt(1 - z * z), c = Math.cos(d * dt), s = Math.sin(d * dt) / d; nx = e * (x * c + (vel + a * x) * s); nv = e * (vel * c - (a * vel + w * w * x) * s) }
        else { const b = vel + w * x; nx = e * (x + b * dt); nv = e * (vel - w * b * dt) }
        if (Math.abs(nx) < fin && Math.abs(nv) < fin * 20) { val = meta; vel = 0; running = false; llego(); return }
        vel = nv; val = meta + nx
    }
}
