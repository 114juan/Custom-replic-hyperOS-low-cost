// Al abrir una app, su icono crece hasta ser la ventana (como en la tablet).
// Recuerda donde se abrio la ultima vez para ir directo a ese sitio; si cambia, corrige sobre la marcha sin perder velocidad.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
Item {
    id: l
    property bool activa: false; property string dir: ""; property string icono: ""
    property string antes: ""; property string nueva: ""; property int hd: 0; property int hace: 0; property var w: null; property real f: 0
    property var va_: [0, 26, 1366, 742]; property double vista: 0; property bool acaba: false
    property real sale: 0; property real pulso: 1; readonly property bool espera: activa && !w && !acaba && limite.running
    readonly property bool grande: va_[2] >= width - 2 && va_[3] >= height - 40   // maximizada: el fondo retrocede; si no, se queda quieto
    readonly property real p: Math.max(0, Math.min(1, (cw.val - 60) / Math.max(1, va_[2] - 60)))
    signal termina(int ms); signal pide(string o)
    // la app ya estaba abierta: el icono crece hasta su ventana, que se activa cuando casi se ha llegado (hacerlo antes cuesta un fotograma)
    property bool trae_: false; property bool puesta: true; property bool llevada: false
    function trae(o) { limite.stop(); w = o; nueva = o.id; trae_ = true; puesta = llevada = false; hacia([o.gx, o.gy, o.gw, o.gh]); pide("trae " + o.id); pide("hd " + o.id) }
    function lleva() { if (!llevada) { llevada = true; pide("lleva") } }
    onPChanged: if (trae_) { const q = Math.max(0, Math.min(1, (p - .06) / .4)); f = Math.max(f, q * q * (3 - 2 * q)); if (p > .993) lleva() }   // ya se sabe como es: se ve desde el principio
    onPuestaChanged: if (puesta) quiza()
    onActivaChanged: if (!activa) para()   // si se pasa a otra capa, sus relojes no deben cerrarla
    property bool colocada: false   // hasta que va() la pone en su punto de partida, la tarjeta seguiria donde acabo la vez anterior
    anchors.fill: parent; visible: activa && colocada
    FileView { id: arch; path: Quickshell.env("HOME") + "/.local/state/hyperos/ventanas.json"; blockLoading: true; printErrors: false; JsonAdapter { id: mem; property var sitios: ({}) } }
    function hacia(g) { va_ = g; cx.meta = g[0]; cy.meta = g[1]; cw.meta = g[2]; ch.meta = g[3] }
    function va(ic, x, y, id) {
        colocada = true; icono = ic; antes = id; nueva = ""; w = null; hd = 0; hace = 0; f = 0; acaba = trae_ = false; funde.stop(); quita.stop(); sale = 0; pulso = 1; forceActiveFocus()
        const an = Math.round(width * .66), al = Math.round(height * .72)
        const g = mem.sitios[ic] || [Math.round((width - an) / 2), Math.round((height - al) / 2), an, al]; va_ = g
        cx.va(x - 30, g[0]); cy.va(y - 30, g[1]); cw.va(60, g[2]); ch.va(60, g[3]); limite.restart()
    }
    function lista(d) {
        if (!activa || w || acaba) return
        const o = nueva ? d.v.find(x => x.id === nueva) : d.v.length && d.v[0].id !== antes && d.v[0].act === 1 ? d.v[0] : null; if (!o) return
        w = o; vista = Date.now() - hace; limite.stop(); const g = [o.gx, o.gy, o.gw, o.gh]; hacia(g)
        if (JSON.stringify(mem.sitios[icono]) !== JSON.stringify(g)) { const s = Object.assign({}, mem.sitios); s[icono] = g; mem.sitios = s; arch.writeAdapter() }
        funde.restart()
    }
    function para() { colocada = false; limite.stop(); funde.stop(); cierra.stop(); quita.stop(); sale = 0; for (const r of [cx, cy, cw, ch]) r.salta(r.val); f = 0; w = null; trae_ = false; icono = "" }
    // la ventana real esta debajo con su propia entrada (0,42 s): se descubre cuando ya esta quieta
    function quiza() { if (w && f === 1 && !cw.running && !ch.running && !cx.running && !cy.running && !acaba) { if (trae_) { lleva(); if (puesta) { acaba = true; termina(1) } return } acaba = true; cierra.interval = Math.max(1, 480 - (Date.now() - vista)); cierra.restart() } }
    Timer { id: cierra; onTriggered: l.termina(1) }
    Suave { id: cx; dur: .48; onLlego: l.quiza() } Suave { id: cy; dur: .48; onLlego: l.quiza() }
    Suave { id: cw; dur: .48; onLlego: l.quiza() } Suave { id: ch; dur: .48; onLlego: l.quiza() }
    SequentialAnimation { id: funde; PauseAnimation { duration: Math.max(0, 90 * (1 - l.p)) * Tema.lento } NumberAnimation { target: l; property: "f"; to: 1; duration: 260 * Tema.lento; easing.type: Easing.InOutQuad } ScriptAction { script: l.quiza() } }
    // como en la tablet, la tarjeta espera a que la app dibuje; si pasa de aqui (o se pulsa o se da a Esc) se funde y deja ver el escritorio
    Timer { id: limite; interval: 4500; onTriggered: l.deja() }
    function deja() { if (w || acaba) return; acaba = true; limite.stop(); quita.start(); termina(260) }
    NumberAnimation { id: quita; target: l; property: "sale"; to: 1; duration: 240 * Tema.lento; easing.type: Easing.InOutQuad }
    Keys.onEscapePressed: deja()
    MouseArea { anchors.fill: parent; enabled: l.espera; onClicked: l.deja() }
    // si tarda, el icono respira despacio: se ve que sigue en ello
    SequentialAnimation { running: l.espera; PauseAnimation { duration: 900 } SequentialAnimation { loops: Animation.Infinite
        NumberAnimation { target: l; property: "pulso"; to: .6; duration: 700; easing.type: Easing.InOutSine } NumberAnimation { target: l; property: "pulso"; to: 1; duration: 700; easing.type: Easing.InOutSine } } }
    Image { id: im; visible: false; cache: false; asynchronous: true; source: l.w && l.w.ver > 0 ? l.dir + l.w.id + "-" + l.w.ver + ".ppm" : "" }
    Image { id: ig; visible: false; cache: false; asynchronous: true; source: l.hd > 0 && l.nueva && l.activa ? l.dir + l.nueva + "-hd" + l.hd + ".ppm" : "" }
    RectangularShadow { visible: !l.grande; anchors.fill: caja; anchors.topMargin: 6; radius: caja.radius; blur: 22; color: "#000000"; opacity: .45 * l.p * caja.opacity }
    Rectangle {
        id: caja
        // la imagen de la ventana nunca se deforma: mientras crece se recorta a la forma de la tarjeta
        readonly property vector4d corte: { const a = width / Math.max(1, l.va_[2]), b = height / Math.max(1, l.va_[3]), s = Math.max(a, b, .001); return Qt.vector4d((1 - a / s) / 2, 0, a / s, b / s) }
        x: cx.val; y: cy.val; width: cw.val; height: ch.val
        radius: 18 + ((l.grande ? 0 : 14) - 18) * l.p; color: "#242424"; opacity: Math.min(1, l.p * 6) * (1 - l.sale); scale: 1 - .05 * l.sale
        Dibujo { lado: 128; anchors.centerIn: parent; width: 60 + 36 * l.p; height: width; nombre: l.icono; opacity: (1 - l.f) * l.pulso; visible: opacity > .01 }
        Foto { anchors.fill: parent; src: ig.status === Image.Ready ? ig : im; uv: caja.corte; opacity: ig.status === Image.Ready || im.status === Image.Ready ? l.f : 0; visible: opacity > 0; radio: caja.radius }
    }
}
