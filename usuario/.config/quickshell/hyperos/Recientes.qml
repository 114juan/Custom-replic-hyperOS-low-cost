// Alt+Tab como en HyperOS: dos filas, lo mas nuevo arriba a la derecha, y la eleccion envuelta en un recuadro gris.
// Todo es un solo plano visto por una camara: al abrir se aleja desde la ventana actual y al soltar se acerca a la elegida.
// La camara nunca salta: si se suelta a medias, sigue desde donde esta con la velocidad que lleva.
import Quickshell
import QtQuick
Item {
    id: v
    property bool activa: false; property bool dentro: false; readonly property bool vivo: fase === 1; property var foto: null; property string dir: ""
    property alias globos: dock.globos; property var ventanas: []; property int sel: 0; property bool confirma: false
    property bool usaFoto: false; property int destino: -1
    property var pendiente: null
    // las que se estan cerrando (pueden ser varias seguidas). «cubre»: las demas ya ocupan su sitio, sin esperar a que terminen de irse
    property var cierran: []; readonly property string cerrando: cierran.length ? cierran[0] : ""; property bool cubre: false; property bool cambiada: false; readonly property int quedan: ventanas.length - (cubre ? ventanas.filter(w => cierran.includes(w.id)).length : 0)
    function sitio(i) { if (!cubre) return i; let k = i; for (let j = 0; j < i; j++) if (cierran.includes(ventanas[j].id)) k--; return k }
    readonly property int ancho: width; readonly property int alto: height
    readonly property int cw: 340; readonly property int ch: 191; readonly property int paso: 374
    readonly property bool una: quedan <= 2; readonly property int cols: una ? Math.max(1, quedan) : Math.ceil(quedan / 2)
    readonly property real total: cols * paso - (paso - cw)
    readonly property bool cabe: total <= ancho - 86
    property real meta: 0; readonly property real desp: dsp.val; Suave { id: dsp; meta: v.meta; vale: v.vivo && v.ab > .5; dur: .5 }
    // ---- fase: 0 = pegada a la ventana actual, 1 = vista de todas, 2 = hacia la elegida, 3 = de vuelta a la actual
    property int fase: 0; property bool fijo: true; property bool pegada: false; property bool lado: false; property bool flota: false; property bool detras: false   // detras: la elegida ya se ve entera debajo de las que flotan
    readonly property real tAbre: .54; readonly property real tVa: .5; readonly property real tPase: .5
    readonly property real ab: abr.val; Suave { id: abr; meta: v.vivo ? 1 : 0; vale: !v.fijo; dur: v.tAbre; durBaja: .34 }
    // la camara: escala y origen del plano. Las tres se mueven a la vez, asi cada punto va en linea recta
    Suave { id: cs; val: 1; meta: 1 } Suave { id: cX } Suave { id: cY }
    Suave { id: av; onLlego: if (v.fase > 1) v.llego_() }   // reloj del movimiento en curso
    // la ventana elegida se activa al llegar, con todo quieto (cambiarla en plena carrera cuesta un fotograma, y al 90 % tambien se notaba), y la capa espera a que este puesta
    property bool puesta: true; property bool parada: false
    function llego_() { if (fase === 2 && !puesta) { parada = true; pide("lleva") } else acabo() }
    onPuestaChanged: if (puesta && parada) { parada = false; acabo() }
    // pase directo: las ventanas se encogen un poco a mitad de camino
    readonly property real bache: lado && fase === 2 ? Math.pow(Math.sin(Math.PI * av.u), 2) : 0; readonly property real enc: 1 - .1 * bache
    readonly property real esc: cs.val * enc; readonly property real ox: ancho / 2 + (cX.val - ancho / 2) * enc; readonly property real oy: alto / 2 + (cY.val - alto / 2) * enc
    // hueco extra a la izquierda: la que llega en un pase directo entra justo desde el borde
    readonly property real aire: air.val; Suave { id: air; dur: v.tPase }
    // lo que hay que tapar en la foto del escritorio, porque se esta dibujando aparte
    readonly property var hueco: fase === 2 && !flota && !lado ? ventanas[destino] || null : pegada ? ventanas[0] || null : null
    function camara(s, x, y, t) { cs.dur = cs.durBaja = cX.dur = cX.durBaja = cY.dur = cY.durBaja = av.dur = t; cs.meta = s; cX.meta = x; cY.meta = y; av.va(0, 1) }
    function clava(s, x, y) { cs.meta = s; cX.meta = x; cY.meta = y; cs.salta(s); cX.salta(x); cY.salta(y) }
    // la camara que deja la tarjeta (px, py) justo encima de su ventana
    function frente(w, px, py) { const s = w.gw / cw; return [s, w.gx - px * s, w.gy - py * s] }
    signal pide(string o); signal termina(int ms); signal acabo()
    anchors.fill: parent; visible: activa
    function xBase(i) { return (cabe ? (ancho + total) / 2 : ancho - 43) - cw - (una ? i : Math.floor(i / 2)) * paso }
    function yBase(i) { return (una ? 262 : i % 2 ? 405 : 146) + Math.round((alto - 768) / 2) }
    function tope(x) { return cabe ? 0 : Math.max(0, Math.min(total - ancho + 86, x)) }
    function encuadra() { const x = xBase(sel); meta = tope(Math.max(43 - x, Math.min(meta, ancho - 43 - cw - x))) }
    onSelChanged: encuadra()
    function app(w) {
        const d = DesktopEntries.heuristicLookup(w.clase) || DesktopEntries.heuristicLookup(w.inst); if (d) return d
        const c = [w.clase.toLowerCase(), w.inst.toLowerCase()].filter(x => x)   // algunas ventanas solo coinciden con el programa que las abre
        return DesktopEntries.applications.values.find(e => !e.noDisplay && e.command.length && (c.includes(e.command[0].split("/").pop().toLowerCase()) || c.includes(e.id.split(".").pop().toLowerCase()))) || null
    }
    function nombre(w) { const a = app(w); const b = a ? a.name : w.clase; return ventanas.filter(o => o.clase === w.clase).length > 1 ? w.titulo.replace(/ [-—] (Mozilla Firefox|Google Chrome|Thunar)$/, "").replace(/^Terminal - /, "") || b : b }
    function icono(w) { const a = app(w); return a ? a.icon : w.clase.toLowerCase() }
    // ---- ordenes del ayudante
    function entrada(d, limpia) {
        espera.stop(); solapa.stop(); cubre = cambiada = false; cierran = []; pendiente = null; confirma = false
        const hay = d.v.length > 0 && d.v[0].act === 1, suya = hay && !limpia && activa && fase > 1 && !flota ? busca(d.v[0].id) : null
        if (suya) {   // otra vez Alt+Tab sin haber acabado: la ventana que llegaba sigue su camino, ahora como la actual
            const s = esc, x0 = ox + suya.px * s, y0 = oy + suya.py * s, vs = cs.vel, f0 = suya.px, f1 = suya.py, vx = cX.vel, vy = cY.vel; fase = 0; lado = flota = false; air.salta(0); destino = -1; usaFoto = false; pegada = true; meta = 0; ventanas = d.v; sel = d.sel; encuadra(); dsp.salta(meta)
            const nx = xBase(0) + meta, ny = yBase(0); cs.running = cX.running = cY.running = false; cs.pon(s, vs); cX.pon(x0 - nx * s, vx + (f0 - nx) * vs); cY.pon(y0 - ny * s, vy + (f1 - ny) * vs)
            const f = frente(d.v[0], nx, ny); camara(f[0], f[1], f[2], tVa); return
        }
        fijo = true; fase = 0; destino = -1; lado = flota = false; air.salta(0); meta = 0; ventanas = d.v; sel = d.sel; encuadra(); pegada = limpia && hay; usaFoto = pegada && d.foto !== 0; av.salta(1)
        if (pegada) { const f = frente(d.v[0], xBase(0) + meta, yBase(0)); clava(f[0], f[1], f[2]) } else clava(1.1, -ancho * .05, -alto * .05)
        fijo = false
    }
    // la capa ya esta en pantalla
    function empieza() { if (destino >= 0) pasa(); else if (fase === 0) { fase = 1; camara(1, 0, 0, tAbre) } }
    function lista(d) { if (cerrando || (activa && (destino >= 0 || !vivo))) { pendiente = d; return } ventanas = d.v; if (activa && destino < 0) { sel = d.sel; encuadra() } }
    function elige(n) { if (pendiente) pendiente.sel = n; else sel = n }
    function mini(id, ver) { const t = busca(id); if (t) { t.ver = ver; if (activa && vivo) t.fresca = true } }
    function nitida(id, ver) { const t = busca(id); if (t) t.hd = ver }
    function busca(id) { for (let i = 0; i < tarjetas.count; i++) { const t = tarjetas.itemAt(i); if (t && t.modelData.id === id) return t } return null }
    Medidor { id: medc; nombre: "tarjeta que se cierra"; limite: 1000 }
    function vuela(id) { if (!activa || destino >= 0 || cierran.includes(id)) return; medc.empieza(); cambiada = true; cierran = cierran.concat(id); if (cubre) mide_(); else solapa.restart(); espera.vueltas = 0; espera.restart() }
    function mide_() { meta = tope(meta) }   // con menos columnas, el plano puede quedar corto
    Timer { id: solapa; interval: 130 * Tema.lento; onTriggered: { v.cubre = true; v.mide_() } }
    // la lista nueva se pone con todo ya quieto en su sitio: no se mueve nada al cambiarla
    function asienta() { espera.stop(); solapa.stop(); const p = pendiente; pendiente = null; if (p) { ventanas = p.v; sel = p.sel } cubre = false; cierran = []; if (activa && destino < 0) encuadra() }
    function acaba(i) {
        if (pendiente) asienta()   // el numero que llega ya es de la lista nueva
        if (i < 0 || i >= ventanas.length) { vuelve(); return }
        destino = i; if (i !== 0 || !usaFoto) pide("hd " + ventanas[i].id); if (!dentro) return   // aun no ha entrado: arranca en empieza()
        if (ab < .35 && pegada && i > 0) { pasa(); return }
        const w = ventanas[i], f = frente(w, xBase(i) + meta, yBase(i)); fase = 2; camara(f[0], f[1], f[2], tVa); termina(1500)
    }
    // se solto antes de que la vista llegara a formarse: pasa directo de una ventana a la otra
    function pasa() {
        const a = ventanas[0], b = ventanas[destino]; if (!b) { vuelve(); return }
        const x = xBase(0) + meta, y = yBase(0)
        // minimizada sin foto todavia: no hay nada que dibujar; la capa se quita ya y se ve crecer la ventana de verdad desde el dock
        if (b.min && !b.ver) { flota = true; fase = 2; termina(1500); if (puesta) acabo(); else { parada = true; pide("lleva") } return }
        if (pegada && destino > 0 && llena(a) && llena(b)) { lado = true; air.salta(Math.max(0, (cX.val + x * cs.val) / cs.val - (paso - cw))); air.arranca(); const f = frente(b, x - paso, y); fase = 2; camara(f[0], f[1], f[2], tPase) }
        else { flota = true; const n = busca(b.id); detras = llena(b) && !b.min && ventanas.slice(1, destino).every(w => w.min || !llena(w)); fase = 2; if (n) n.nace(); if (pegada) { const f = frente(a, x, y); camara(f[0], f[1], f[2], .4) } else camara(1, 0, 0, .4) }
        termina(1500)
    }
    function llena(w) { return w.gw >= ancho - 2 }
    function vuelve() { if (!dentro) { termina(1); return } if (pendiente) asienta()
        if (cambiada && ventanas.length && !cierran.includes(ventanas[0].id)) { cambiada = pegada = usaFoto = false; pide("activa " + ventanas[0].id); acaba(0); return }   // la de antes puede no existir ya: va a la primera que queda
        if (cierran.length) pegada = false; destino = -1; fase = 3; if (pegada) { const f = frente(ventanas[0], xBase(0) + meta, yBase(0)); camara(f[0], f[1], f[2], tVa) } else camara(1.1, -ancho * .05, -alto * .05, .34); termina(1500) }
    function suelta() { fijo = true; parada = false; fase = 0; destino = -1; lado = flota = pegada = false; av.salta(1); if (pendiente) asienta(); cierran = []; cubre = false }
    Timer { id: espera; property int vueltas: 0; interval: 620 * Tema.lento; onTriggered: { const p = v.pendiente; if ((!p || p.v.some(w => v.cierran.includes(w.id))) && ++vueltas < 3) { restart(); return } v.asienta() } }   // si el programa pregunta antes de cerrarse, la tarjeta vuelve

    MouseArea { anchors.fill: parent; onClicked: v.pide("cancela"); onWheel: w => v.meta = v.tope(v.meta + (w.angleDelta.y < 0 ? 1 : -1) * v.paso / 2) }
    Rectangle { anchors.fill: parent; color: "black"; visible: v.lado }
    // recuadro gris que envuelve icono, nombre y miniatura (medido en la foto: #4b4b4b con borde #939393). Es un marco con hueco que
    // se desliza POR ENCIMA de las tarjetas: por detras solo se le veian trozos entre las rendijas. Los nombres van encima de el.
    // Cada borde va por su cuenta: el de delante sale antes y el de atras lo sigue, asi se estira un poco y fluye
    ShaderEffect {
        id: marco; z: 20; readonly property real mx: v.xBase(v.sel); readonly property real my: v.yBase(v.sel); readonly property bool sigue: v.vivo && v.ab > .6; readonly property real e: v.esc
        Suave { id: bi; meta: marco.mx; vale: marco.sigue; dur: .46; durBaja: .4 } Suave { id: bd; meta: marco.mx + v.cw; vale: marco.sigue; dur: .4; durBaja: .46 }
        Suave { id: bs; meta: marco.my; vale: marco.sigue; dur: .46; durBaja: .4 } Suave { id: bb; meta: marco.my + v.ch; vale: marco.sigue; dur: .4; durBaja: .46 }
        x: v.ox + (bi.val + v.desp - 8) * e; y: v.oy + (bs.val - 49) * e; width: (bd.val - bi.val + 16) * e; height: (bb.val - bs.val + 57) * e
        property vector2d tam: Qt.vector2d(width, height); property vector4d hueco: Qt.vector4d(8 * e + .7, 49 * e + .7, width - 16 * e - 1.4, height - 57 * e - 1.4); property real radio: 30 * e; property real dentro: 22 * e
        property color color: "#4b4b4b"; property color borde: "#939393"; fragmentShader: "marco.frag.qsb"
        Suave { id: ve_; meta: v.cerrando ? 0 : 1; vale: v.vivo; dur: .3; durBaja: .18 }   // se aparta mientras una tarjeta se cierra
        opacity: v.ventanas.length > 0 ? ve_.val * Math.max(0, v.ab * 2.5 - 1.5) : 0; visible: opacity > .01
    }
    Item { id: letras; anchors.fill: parent; z: 21 }
    Item { id: semilla; opacity: .004 }
    Repeater {
        id: tarjetas; model: Modelo { lista: v.ventanas }
        Item {
            id: t; required property var modelData; required property int index
            property int ver: modelData.ver; property int hd: 0; onModelDataChanged: ver = modelData.ver
            readonly property var w: modelData
            readonly property bool actual: index === 0 && v.pegada; readonly property bool meta_: index === v.destino; readonly property bool sube: v.cierran.includes(w.id); onSubeChanged: if (sube) { xf = bbx.val; yf = bby.val } else if (tir.val < 0) { tir.meta = 1; tir.meta = 0 }
            readonly property bool viaFoto: index === 0 && v.usaFoto && v.foto !== null; readonly property bool lleno: v.llena(w)
            // m: 0 = tarjeta (solo el contenido), 1 = la ventana entera, con su barra y su forma
            readonly property real m: mm.val; Suave { id: mm; vale: !v.fijo; dur: v.fase === 1 ? v.tAbre : v.tVa; meta: v.fase === 1 ? 0 : v.fase === 2 && !v.flota ? (t.meta_ || v.lado && t.actual ? 1 : 0) : t.actual || v.flota && t.meta_ ? 1 : 0 }
            readonly property real bx: bbx.val; readonly property real by: bby.val; readonly property int sitio: v.sitio(index); property real xf: 0; property real yf: 0   // la que se cierra sube desde donde estaba, aunque las demas se recoloquen
            Suave { id: bbx; meta: t.sube ? t.xf : v.xBase(t.sitio); vale: v.vivo; dur: .48 } Suave { id: bby; meta: t.sube ? t.yf : v.yBase(t.sitio); vale: v.vivo; dur: .48 }
            readonly property real vuelo: vue.val; Suave { id: vue; meta: t.sube ? 1 : 0; dur: .44; durBaja: .36 }
            // con la ventana actual a pantalla completa las demas ya estan en el plano, fuera de la vista; si flota, aparecen
            function nace() { opa.salta(0); if (opa.meta > 0) opa.arranca() }   // con su foto ya lista el destino no cambia: hay que arrancarla a mano
            readonly property real op: opa.val; Suave { id: opa; vale: !v.fijo; dur: .34; durBaja: v.fase === 2 ? .26 : .34; meta: v.fase === 1 || t.actual && !(v.fase === 2 && !v.lado && !v.flota) || v.fase === 2 && t.meta_ && (!v.flota || t.hayFoto) || v.fase === 0 && v.pegada && v.ventanas.length > 0 && v.llena(v.ventanas[0]) ? 1 : 0 }
            // sitio en el plano; en un pase directo la elegida viene de la izquierda de la actual
            readonly property bool alLado: v.lado && meta_; readonly property bool suelta: v.flota && meta_
            readonly property real px: alLado ? v.xBase(0) + v.desp - v.paso - v.aire : bx + v.desp; readonly property real py: alLado ? v.yBase(0) : by
            readonly property real chico: v.detras ? 1 : .92 + .08 * op
            x: suelta ? w.gx + w.gw * (1 - chico) / 2 : v.ox + px * v.esc; y: suelta ? w.gy + w.gh * (1 - chico) / 2 : v.oy + py * v.esc - vuelo * 130 + tir.val
            width: suelta ? w.gw * chico : v.cw * v.esc; height: suelta ? w.gh * chico : (v.ch + (w.gh * v.cw / w.gw - v.ch) * m) * v.esc
            z: sube ? 12 : meta_ ? 11 : actual ? 10 : 1
            visible: opacity > .004 && x < v.ancho && x + width > 0 && y < v.alto && y + height > 0
            opacity: (1 - vuelo * vuelo * (3 - 2 * vuelo)) * op * (1 + Math.max(-.5, tir.val / 500))
            Resorte { id: apr; meta: rat.pressed ? .97 : 1; z: .99; entra: .3; sale: .15 } scale: (1 - .12 * vuelo) * apr.val
            // recorte: en la tarjeta solo el contenido, en grande la ventana entera con su barra
            readonly property real rw: Math.min((w.u1 - w.u0) * w.gw, (w.v1 - w.v0) * w.gh * v.cw / v.ch) / w.gw; readonly property real rh: rw * w.gw * v.ch / v.cw / w.gh
            readonly property real gg: suelta ? 1 : m
            readonly property vector4d rec: Qt.vector4d(w.u0 * (1 - gg), w.v0 * (1 - gg), rw + (1 - rw) * gg, rh + (1 - rh) * gg)
            readonly property vector4d recFoto: Qt.vector4d((w.gx + rec.x * w.gw) / v.ancho, (w.gy + rec.y * w.gh) / v.alto, rec.z * w.gw / v.ancho, rec.w * w.gh / v.alto)
            readonly property real redondo: 22 + ((lleno ? 0 : 14) - 22) * gg + 24 * v.bache
            Rectangle { anchors.fill: parent; radius: t.redondo; color: "#242424"; visible: !t.hayFoto
                Dibujo { anchors.centerIn: parent; width: 64; height: 64; nombre: v.icono(t.w) } }
            Image { id: chica; visible: false; cache: false; asynchronous: true; retainWhileLoading: true; smooth: true; source: t.ver > 0 ? v.dir + t.w.id + "-" + t.ver + ".ppm" : "" }
            Image { id: grande; visible: false; cache: false; asynchronous: true; smooth: true; source: t.hd > 0 && (t.index === 1 || v.activa && (t.meta_ || t.index === v.sel || t.actual && !v.usaFoto)) ? v.dir + t.w.id + "-hd" + t.hd + ".ppm" : "" }
            // la captura grande sube a la grafica antes de hacer falta (un punto invisible): asi el primer fotograma no la espera
            Foto { parent: semilla; width: 1; height: 1; visible: grande.status === Image.Ready; src: grande }
            readonly property bool nitida: grande.status === Image.Ready && (suelta || m > .02 && v.fase !== 1 || actual)
            readonly property bool hayFoto: viaFoto || chica.status === Image.Ready || grande.status === Image.Ready
            Foto { anchors.fill: parent; borra: t.viaFoto ? v.linea : Qt.vector4d(0, 0, 0, 0); visible: t.hayFoto; src: t.viaFoto ? v.foto : t.nitida || chica.status !== Image.Ready ? grande : chica; uv: t.viaFoto ? t.recFoto : t.rec
                radio: t.redondo }
            // la foto de la pantalla trae la linea del dock: ya en su sitio, la tarjeta pasa a la miniatura limpia
            property bool fresca: false; Connections { target: v; function onActivaChanged() { t.fresca = false } } Resorte { id: lim; meta: t.fresca && t.viaFoto ? 1 : 0; z: 1; entra: .3 }
            Foto { anchors.fill: parent; visible: t.viaFoto && lim.val > .01 && chica.status === Image.Ready; opacity: lim.val * Math.max(0, 1 - t.m * 4); src: chica; uv: t.rec; radio: t.redondo }
            Row {
                parent: letras; x: t.x + 5 * v.esc; y: t.y - 39 * v.esc; scale: v.esc; layer { enabled: v.esc !== 1; smooth: true } transformOrigin: Item.TopLeft; spacing: 7; opacity: t.opacity * Math.max(0, v.ab * 2.5 - 1.5); visible: opacity > .01 && t.visible
                Dibujo { lado: 32; width: 32; height: 32; nombre: v.icono(t.w) }
                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 250); text: v.nombre(t.w); color: Tema.texto; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 16 } }
            }
            MouseArea { id: rat; enabled: v.vivo; anchors { fill: parent; topMargin: -39 } hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                // como en la tablet: arrastrar la tarjeta hacia arriba la cierra; si se suelta antes, vuelve a su sitio
                property real y0: 0; property bool movida: false; onPressed: e => { y0 = mapToItem(v, e.x, e.y).y; movida = false }
                onPositionChanged: e => { if (!(pressedButtons & Qt.LeftButton)) return; const d = mapToItem(v, e.x, e.y).y - y0; if (!movida && d > -12) return; movida = true; tir.salta(Math.min(0, d + 12)) }
                onReleased: { if (movida && tir.val < -70) v.pide("cierra " + t.w.id); else { tir.meta = 1; tir.meta = 0 } }   // si se cierra, sigue subiendo desde donde se solto onCanceled: { tir.meta = 1; tir.meta = 0 }
                onClicked: e => { if (!movida) v.pide((e.button === Qt.MiddleButton ? "cierra " : "activa ") + t.w.id) } }
            Suave { id: tir; dur: .3 }
            // cerrar sin rodeos: la X esta siempre a la vista y se pulsa en 44 px aunque se dibuje pequena
            Rectangle { parent: letras; x: t.x + t.width - 33 * v.esc; y: t.y - 37 * v.esc; width: 28; height: 28; radius: 14; scale: v.esc * hx.val; layer { enabled: v.esc !== 1 || hx.val !== 1; smooth: true } transformOrigin: Item.TopLeft
                opacity: t.opacity * Math.max(0, v.ab * 2.5 - 1.5) * (equis.containsMouse || rat.containsMouse || t.index === v.sel ? 1 : .6); visible: opacity > .01 && t.visible
                color: equis.containsMouse ? Tema.rojo : t.index === v.sel ? "#6a6a6a" : "#2e2e2e"; Behavior on color { ColorAnimation { duration: 140 } }
                Hunde { id: hx; zona: equis; a: .86 } Simbolo { anchors.centerIn: parent; text: "close"; tam: 17 }
                MouseArea { id: equis; enabled: v.vivo; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: v.pide("cierra " + t.w.id) } }
        }
    }
    Rectangle {
        z: 30; visible: v.ventanas.length > 0 && v.ab > .01; opacity: v.ab; y: 36 - 14 * (1 - v.ab); anchors { right: parent.right; rightMargin: 43 }
        width: anl.val; height: 45; Suave { id: anl; meta: limpia.width + 44; vale: v.vivo && v.ab > .9; dur: .3 } Hunde { id: hl; zona: ml; a: .95 } scale: hl.val; transformOrigin: Item.Right; layer { enabled: hl.val !== 1; smooth: true } radius: 22.5; color: v.confirma ? Tema.rojo : "#2e2e2e"; Behavior on color { ColorAnimation { duration: 220 } }
        Row { id: limpia; anchors.centerIn: parent; spacing: 8
            Vivo { id: escoba; anchors.verticalCenter: parent.verticalCenter; icono: "mop"; lleno: false; gesto: "mece"; durada: .5; tam: 20 }
            Rotulo { text: v.confirma ? "¿Cerrar todas?" : "Cerrar todo"; tam: 16; width: implicitWidth } }
        MouseArea { id: ml; anchors.fill: parent; onPressed: escoba.haz(); onClicked: if (v.confirma) v.pide("cierratodo"); else v.confirma = true }
    }
    // el mismo dock del escritorio, que aqui nace de la linea gris
    property alias apps: dock.apps; property alias abiertas: dock.abiertas
    signal lanza(var app); property vector4d linea: Qt.vector4d(0, 0, 0, 0); property bool sinLinea: false; property bool dockFijo: false   // el dock ya estaba desplegado en el escritorio: se queda donde esta
    DockVista { id: dock; z: 30; flecha: false; width: 560; height: 86; x: (v.ancho - width) / 2; y: v.alto - height; d: v.dockFijo ? 1 : Math.max(0, v.ab * 1.3 - .3); extra: v.sinLinea ? Math.min(1, v.ab * 3) : 1; onToca: a => v.lanza(a) }
}
