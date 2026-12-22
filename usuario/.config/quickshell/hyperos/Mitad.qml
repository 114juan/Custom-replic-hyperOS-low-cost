// Pantalla dividida: al mandar una ventana a media pantalla, las demas se ofrecen en la otra mitad.
// La elegida crece desde su tarjeta hasta llenar la mitad; debajo, la ventana de verdad ya ha tomado ese tamano.
import QtQuick
import "."
Item {
    id: m
    property bool activa: false; property bool vivo: false; property string dir: ""; property var app: null; property var nombre: null
    property int lado: 0; property bool linea: true; property var otras: []; property int sel: 0; property int yendo: -1; property bool puesta: false; property int hd: 0; property string suyo: ""
    signal fuera(); signal termina(int ms); signal pide(string o)
    anchors.fill: parent; visible: activa
    readonly property int medio: Math.round(width / 2); readonly property int zx: lado ? 0 : medio
    readonly property int cols: otras.length > 1 ? 2 : 1; readonly property int filas: Math.ceil(otras.length / cols); readonly property int cw: cols > 1 ? 296 : 420; readonly property int ch: Math.round(cw * 191 / 340)
    readonly property int px: cw + 26; readonly property int py: ch + 62; readonly property int x0: zx + Math.round((medio - (cols * px - 26)) / 2); readonly property int y0: 13 + Math.round((height - (filas * py - 62) + 39) / 2)
    function cx(i) { const f = Math.floor(i / cols), n = f === filas - 1 ? otras.length - f * cols : cols; return x0 + (i % cols) * px + (cols - n) * px / 2 }
    function cy(i) { return y0 + Math.floor(i / cols) * py }
    function abre(l, v) { lado = l; otras = v.slice(0, 6); sel = 0; yendo = -1; puesta = false; hd = 0; suyo = ""; av.salta(0); niti.salta(0); forceActiveFocus() }
    function elige(i) { if (yendo >= 0 || !vivo || !otras[i]) return; sel = i; yendo = i; suyo = otras[i].id; gx.va(zx, zx); gy.va(0, 0); gw.va(medio, medio); gh.va(height, height); pide("lado " + suyo + " " + (1 - lado)); av.va(0, 1); tope.restart() }
    function sal() { if (yendo < 0 && vivo) termina(260) }
    // donde ha quedado de verdad (las terminales crecen por filas enteras y no llenan la mitad)
    function sitio(id, g) { if (id === suyo && yendo >= 0) { gx.meta = g[0]; gy.meta = g[1]; gw.meta = g[2]; gh.meta = g[3] } }
    Suave { id: gx; dur: .24 } Suave { id: gy; dur: .24 } Suave { id: gw; dur: .24 } Suave { id: gh; dur: .24 }
    function nitida(id, k) { if (id === suyo && yendo >= 0) hd = k }
    function quiza() { if (yendo >= 0 && !av.running && (puesta && !niti.running || !tope.running)) { tope.stop(); termina(1) } }
    onPuestaChanged: quiza()
    Timer { id: tope; interval: 1300 * Tema.lento; onTriggered: m.quiza() }
    Suave { id: av; dur: .5; onLlego: m.quiza() }
    Suave { id: niti; meta: 0; dur: .2; onLlego: m.quiza() }
    readonly property real k: ka.val; Suave { id: ka; meta: m.vivo ? 1 : 0; dur: .4; durBaja: .24 }
    Keys.onPressed: e => { const t = e.key, n = otras.length; e.accepted = true
        if (t === Qt.Key_Return || t === Qt.Key_Enter || t === Qt.Key_Space) elige(sel); else if (t === Qt.Key_Tab) sel = (sel + 1) % n; else if (t === Qt.Key_Backtab) sel = (sel + n - 1) % n
        else if (t === Qt.Key_Right) { if (sel + 1 < n) sel++ } else if (t === Qt.Key_Left) { if (sel > 0) sel-- } else if (t === Qt.Key_Down) { if (sel + cols < n) sel += cols } else if (t === Qt.Key_Up) { if (sel >= cols) sel -= cols }
        else if (![Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Meta, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt].includes(t)) sal() }
    MouseArea { anchors.fill: parent; onClicked: m.sal() }
    Rectangle { x: m.zx; width: m.width - m.medio; height: m.height; color: "#0b0b0c"; opacity: Math.min(1, m.k * 1.5) }
    Rectangle { z: 20; visible: m.linea; anchors.horizontalCenter: parent.horizontalCenter; y: m.height - 11; width: 458; height: 5; radius: 2.5; color: "#a9a9a9"; opacity: m.k }   // la linea de gestos no se corta por la mitad
    ShaderEffect {
        id: marco; z: 5; readonly property bool sigue: m.vivo && m.k > .5
        Suave { id: mx; meta: m.cx(m.sel); vale: marco.sigue; dur: .4 } Suave { id: my; meta: m.cy(m.sel); vale: marco.sigue; dur: .4 }
        x: mx.val - 8; y: my.val - 49 + 14 * (1 - m.k); width: m.cw + 16; height: m.ch + 57
        property vector2d tam: Qt.vector2d(width, height); property vector4d hueco: Qt.vector4d(8.7, 49.7, width - 17.4, height - 58.4); property real radio: 30; property real dentro: 22
        property color color: "#4b4b4b"; property color borde: "#939393"; fragmentShader: "marco.frag.qsb"; opacity: Math.max(0, m.k * 2.5 - 1.5) * (m.yendo < 0 ? 1 : Math.max(0, 1 - av.val * 5)); visible: opacity > .01
    }
    Repeater {
        model: m.otras
        Item {
            id: t; required property var modelData; required property int index; readonly property var w: modelData; readonly property bool es: m.yendo === index; readonly property real q: es ? av.val : 0
            readonly property real e: ee.val; Resorte { id: ee; meta: m.vivo ? 1 : 0; retraso: 130 + Tema.turno(t.index); entra: .42; sale: .2 }
            readonly property real rx: gx.val; readonly property real rw: gw.val
            x: m.cx(index) + (rx - m.cx(index)) * q; y: m.cy(index) + (gy.val - m.cy(index)) * q + 22 * (1 - e); width: m.cw + (rw - m.cw) * q; height: m.ch + (gh.val - m.ch) * q; z: es ? 10 : 1
            opacity: es ? 1 : e * (m.yendo < 0 ? 1 : Math.max(0, 1 - av.val * 3)); visible: opacity > .004
            Image { id: chica; visible: false; cache: false; asynchronous: true; source: t.w.ver > 0 ? m.dir + t.w.id + "-" + t.w.ver + ".ppm" : "" }
            Image { id: grande; visible: false; cache: false; asynchronous: true; source: t.es && m.hd > 0 ? m.dir + t.w.id + "-hd" + m.hd + ".ppm" : ""; onStatusChanged: if (status === Image.Ready) niti.va(0, 1) }
            readonly property real cr: { const aw = (w.u1 - w.u0) * w.gw, ah = (w.v1 - w.v0) * w.gh, s = Math.max(width / Math.max(1, aw), height / Math.max(1, ah)); return s }   // escala con la que la imagen cubre la tarjeta
            readonly property vector4d uv: Qt.vector4d(w.u0, w.v0, Math.min(1, width / cr / w.gw), Math.min(1, height / cr / w.gh))
            Rectangle { anchors.fill: parent; radius: 22 * (1 - t.q); color: "#242424"; visible: chica.status !== Image.Ready; Dibujo { anchors.centerIn: parent; width: 64; height: 64; nombre: { const a = m.app(t.w); return a ? a.icon : t.w.clase.toLowerCase() } } }
            Foto { anchors.fill: parent; visible: chica.status === Image.Ready; src: chica; uv: t.uv; radio: 22 * (1 - t.q) }
            Foto { anchors.fill: parent; visible: opacity > .01; opacity: t.es ? niti.val : 0; src: grande; radio: 22 * (1 - t.q) }
            Row { x: 5; y: -39; z: 6; spacing: 7; opacity: 1 - Math.min(1, t.q * 5); visible: opacity > .01
                Dibujo { lado: 32; width: 32; height: 32; nombre: { const a = m.app(t.w); return a ? a.icon : t.w.clase.toLowerCase() } }
                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, m.cw - 60); text: m.nombre(t.w); color: Tema.texto; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 16 } } }
            MouseArea { anchors { fill: parent; topMargin: -39 } hoverEnabled: true; onEntered: if (m.yendo < 0 && m.k > .9) m.sel = t.index; onClicked: m.elige(t.index) }
        }
    }
}
