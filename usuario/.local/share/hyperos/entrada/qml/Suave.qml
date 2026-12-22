// Movimiento de duracion exacta con el tacto de un muelle: arranca con decision, la velocidad punta es baja y llega
// frenando del todo (velocidad y aceleracion cero), sin cola que haya que cortar. Si el destino cambia a medias
// sigue desde donde esta y con la velocidad que lleva. x(u) = meta - (1-u)^3 (d + k u)
import QtQuick
FrameAnimation {
    id: r
    property real meta: 0; property real val: 0; property real dur: .5; property real durBaja: dur; property bool vale: true
    property real vel: 0; property real t: 0; property real td: 1; property real d: 0; property real k: 0; readonly property real u: running ? Math.min(1, t / td) : 1
    signal llego()
    function salta(x) { running = false; vel = 0; val = x }
    function pon(x, v) { val = x; vel = v || 0; if (running) arranca() }   // cambia de sitio sin perder el movimiento
    function arranca() { td = meta > val ? dur : durBaja; d = meta - val; k = 3 * d - vel * td; t = 0; running = true }
    function va(desde, hasta) { pedida = true; salta(desde); if (meta === hasta) arranca(); else meta = hasta }
    property bool pedida: false; Component.onCompleted: if (!pedida) salta(meta)   // al nacer no se mueve por su cuenta, pero si ya se lo han pedido con va() no se cancela
    onValeChanged: if (!vale) salta(meta)
    onMetaChanged: { if (!vale) salta(meta); else arranca() }
    onTriggered: {
        t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento
        if (t >= td) { val = meta; vel = 0; running = false; llego(); return }
        const u = t / td, w = 1 - u, q = d + k * u; val = meta - w * w * w * q; vel = w * w * (3 * q - w * k) / td
    }
}
