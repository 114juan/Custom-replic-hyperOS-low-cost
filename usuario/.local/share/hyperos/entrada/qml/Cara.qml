// Mira hacia el campo al escribir, niega si la clave falla y sonrie al entrar. Quieta no gasta nada
import QtQuick
import "."
ShaderEffect {
    id: c
    property color tinta: "#c8c8ca"; property real lado: width; property real aro: 2 * Math.max(2, width * .066) / width
    property real ojos: 1 - Math.sin(Math.PI * guino.val); property real boca: gesto.val; property real feliz: ale.val; property vector2d mira: Qt.vector2d(no.x + .1 * lee.val * lado_, .11 * lee.val); property real lado_: 0
    fragmentShader: "cara.frag.qsb"
    property bool atenta: false; property bool contenta: false; property bool triste: false
    Suave { id: lee; meta: c.atenta && !c.contenta ? 1 : 0; dur: .36 } Suave { id: gesto; val: 1; meta: c.triste ? -1 : 1; dur: .3; durBaja: .26 } Suave { id: ale; meta: c.contenta ? 1 : 0; dur: .3 }
    Suave { id: guino; dur: .24; val: 1; meta: 1 } function parpadea() { if (!c.contenta) guino.va(0, 1) }
    function sigue(k) { lado_ = Math.max(-1, Math.min(1, k)) } Behavior on lado_ { Curva { duration: 220 } }
    // niega: tres vaivenes que se apagan
    FrameAnimation { id: no; property real x: 0; property real t: 0; running: false; onTriggered: { t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento; if (t >= .62) { x = 0; running = false } else x = .2 * Math.sin(t / .62 * 18.85) * Math.pow(1 - t / .62, 1.4) } }
    function niega() { no.t = 0; no.running = true; triste = true; pasa.restart() }
    Timer { id: pasa; interval: 1700; onTriggered: c.triste = false }
}
