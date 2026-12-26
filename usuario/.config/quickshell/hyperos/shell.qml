//@ pragma NativeTextRendering
//@ pragma Env FREETYPE_PROPERTIES=autofitter:no-stem-darkening=0 cff:no-stem-darkening=0
//@ pragma IconTheme HyperOS
//@ pragma Env QSG_RENDER_LOOP=threaded
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
ShellRoot {
    id: raiz
    property string abierto: ""
    property bool plena: false   // algo a pantalla completa: el dock se retira del todo
    property real bri: 0.5; readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    function alterna(q) { if (esc.modo === "recientes" && esc.vivo) alt.write("cancela\n"); if (esc.modo === "abre") { lan.deja(); return } abierto = abierto === q ? "" : q }
    function vol(x) { if (audio) { audio.muted = false; audio.volume = Math.max(0, Math.min(1, x)) } }
    function brillo(x) { bri = Math.max(0.03, Math.min(1, x)); if (!pasoBri.running) { pasoBri.pone(); pasoBri.start() } }
    // arrastrando llegan decenas de pasos por segundo: al equipo se le manda uno cada 40 ms y siempre el ultimo
    Timer { id: pasoBri; property string puesto: ""; interval: 40; function pone() { const v = Math.round(raiz.bri * 100) + "%"; if (v === puesto) return false; puesto = v; Lanza.ya(["brightnessctl", "-q", "set", v]); return true } onTriggered: { if (pone()) restart(); else puesto = "" } }
    property real pedido: 0   // para medir cuanto tarda en moverse algo desde que se pide
    function orden(o) {
        pedido = Date.now()
        if (o.startsWith("app ")) abreApp(o.slice(4))
        else if (o.startsWith("dock ")) teclaDock(parseInt(o.slice(5)) - 1)
        else if (o === "arriba" || o === "abajo") { if (esc.fuera) alt.write(o + "\n") }
        else if (o === "ejecuta") { if (abierto === "cajon" && !caj.ordenes) caj.ordenes = true; else { if (abierto !== "cajon") caj.ordenes = true; alterna("cajon") } }
        else if (o === "cajon" || o === "super") alterna("cajon")
        else if (o === "control") alterna("control")
        else if (o === "avisos") alterna("avisos")
        else if (o === "energia") alterna("energia")
        else if (o === "mayus1" || o === "mayus0") isla.mayus(o === "mayus1")
        else if (o === "cascos1" || o === "cascos0") isla.cascos(o === "cascos1")
        else if (o === "wifi1" || o === "wifi0") isla.wifi(o === "wifi1" ? "Red de prueba" : "")   // para probar sin tocar la red
        else if (o === "cargador1" || o === "cargador0") isla.carga(o === "cargador1", UPower.displayDevice.percentage)   // para probar sin enchufar
        else if (o === "emojis") alterna("emojis")
        else if (o === "copias") alterna("copias")
        else if (o === "captura") captura()
        else if (o === "recorte") { if (mini.viva) mini.quita(); alt.write("sitios\n"); alterna("recorte") }
        else if (o === "recientes") alt.write("abre\n")
        else if (o === "escritorio+" || o === "escritorio-") { if (esc.fuera) alt.write(o + "\n") }
        else if (o === "cierra") { if (esc.modo === "recientes" && esc.vivo) alt.write("cancela\n"); else if (esc.modo === "abre") lan.deja(); else if (esc.modo === "mitad") mit.sal(); abierto = "" }
        else if (o === "vol+" || o === "vol-") { if (audio) { vol(audio.volume + (o === "vol+" ? .05 : -.05)); osd.muestra("vol", audio.volume, false) } }
        else if (o === "mudo") { if (audio) { audio.muted = !audio.muted; osd.muestra("vol", audio.volume, audio.muted) } }
        else if (o === "bri+" || o === "bri-") { brillo(bri + (o === "bri+" ? .05 : -.05)); osd.muestra("bri", bri, false) }
    }
    Process { running: true; command: ["bash", "-c", "f=$XDG_RUNTIME_DIR/hyperos.fifo; n=hyper-fifo$DISPLAY; pkill -f \"^$n\"; rm -f $f; mkfifo $f; exec 3<>$f; exec -a $n cat <&3"]; stdout: SplitParser { onRead: l => raiz.orden(l.trim()) } }
    Process { running: true; command: ["sh", "-c", "brightnessctl -m | cut -d, -f4"]; stdout: StdioCollector { onStreamFinished: raiz.bri = parseInt(text) / 100 || .5 } }
    Process {
        id: alt; running: true; stdinEnabled: true; command: ["sh", "-c", "rm -f $XDG_RUNTIME_DIR/hyperos/*.ppm; exec $HOME/.local/bin/hyper-ventanas \"$@\"", "_"].concat(raiz.pantalla)
        onExited: revive.start()
        stdout: SplitParser { onRead: l => {
            const i = l.indexOf(" "), q = i < 0 ? l : l.slice(0, i), r = i < 0 ? "" : l.slice(i + 1)
            if (q === "tono") est.tono = r === "-" ? "" : r
            else if (q === "toque") { const p = r.split(" "); gota.toque(+p[0], +p[1]) }
            else if (q === "tapa") { dock.tapado = r !== "0"; raiz.plena = r === "2" }
            else if (q === "ve") { console.info("ENTRADA " + r); if (esc.mirando) esc.entra() }
            else if (q === "foto") raiz.llegaFoto(parseInt(r))
            else if (q === "copia") { if (Date.now() < raiz.calla) return; raiz.vigente = 0; if (lee.running) lee.otra = true; else lee.running = true }
            else if (q === "sitios") rcr.sitios = JSON.parse(r)
            else if (q === "abre" || q === "rapido") raiz.entraRecientes(JSON.parse(r), q === "rapido")
            else if (q === "sel") rec.elige(parseInt(r))
            else if (q === "mini") { const p = r.split(" "); rec.mini(p[0], parseInt(p[1])) }
            else if (q === "hd") { const p = r.split(" "); rec.nitida(p[0], parseInt(p[1])); if (lan.activa && lan.nueva === p[0]) lan.hd = parseInt(p[1]); mit.nitida(p[0], parseInt(p[1])) }
            else if (q === "nueva") { const p = r.split(" "); if (lan.activa) { lan.nueva = p[0]; lan.hd = parseInt(p[1]); lan.hace = parseInt(p[2]) || 0 } }
            else if (q === "cerrando") rec.vuela(r)
            else if (q === "lista") { const d = JSON.parse(r); lan.lista(d); rec.lista(d) }
            else if (q === "fin") { rec.parada = false; rec.puesta = false; raiz.finRecientes(parseInt(r)) }
            else if (q === "puesta") rec.puesta = lan.puesta = mit.puesta = true
            else if (q === "vista") { if (raiz.espera === "abre") raiz.espera = ""; raiz.porLanzar = null; sinFoto.stop() }   // ya se veia entera: solo recibe el foco
            else if (q === "sitio") { const p = r.split(" "); mit.sitio(p[0], p.slice(1).map(Number)) }
            else if (q === "mitad") { const p = r.split(" "); if (!esc.fuera || espera || raiz.plena || dock.fuera) return; raiz.mitad = [parseInt(p[0]), p[1]]; espera = "mitad"; alt.write("foto\n"); sinFoto.restart() }
            else if (q === "cancela") { if (esc.modo === "recientes") rec.vuelve() }
            else if (q === "listo") return
            else if (q === "foco") return
            else raiz.orden(q) } }
    }
    Timer { id: revive; interval: 1000; onTriggered: alt.running = true }
    // la pantalla en la que vive el panel; si cambia (resolucion, monitor externo), el ayudante empieza de nuevo con la medida buena
    readonly property var pantalla: { const s = esc.screen || Quickshell.screens[0]; return s ? [s.x, s.y, s.width, s.height].map(String) : [] }
    onPantallaChanged: cambioPantalla.restart()
    property string pantallaVieja: ""; Timer { id: cambioPantalla; interval: 700; onTriggered: { const p = raiz.pantalla.join(" "); if (raiz.pantallaVieja && p !== raiz.pantallaVieja && alt.running) alt.running = false; raiz.pantallaVieja = p } }
    // una sola ventana para todo: pide la foto de la pantalla, la pone encima y anima desde ahi
    // "fotol": la foto ya sin lo que pone en la barra, para las capas que la dibujan viva encima
    property int foto: 0; property string espera: ""; property int finRapido: -1
    onAbiertoChanged: { gota.cierra()
        if (abierto) { if (!esc.fuera) { const de = esc.vivo ? esc.modo : ""; esc.cambia(abierto); if (de === "emojis" && abierto === "copias") { cop.releva(); emo.cede() } else if (de === "copias" && abierto === "emojis") { emo.releva(); cop.cede() } } else { espera = abierto; const o = ["control", "avisos", "energia", "cajon"].includes(abierto) ? "fotol\n" : "foto\n"; if (gota.viva) gota.luego = o; else alt.write(o); sinFoto.restart() } }
        else { espera = ""; if (["cajon", "control", "energia", "avisos", "emojis", "recorte", "copias", "menu"].includes(esc.modo)) esc.cierra(["emojis", "recorte", "copias"].includes(esc.modo) ? 260 : esc.modo === "menu" ? 200 : 0) }
    }
    function llegaFoto(k) { foto = k; if (espera) { const m = espera; espera = ""; sinFoto.stop(); esc.prepara(k, m) } }
    // ---- dock: las 5 ultimas apps usadas. Cada una conserva su sitio; la nueva ocupa el de la mas olvidada
    readonly property int cuantas: 5
    FileView { id: fdock; path: Quickshell.env("HOME") + "/.local/state/hyperos/dock.json"; blockLoading: true; printErrors: false; JsonAdapter { id: mem; property var orden: ["google-chrome", "firefox", "hyper-archivos", "xfce4-terminal", "hyper-ajustes"]; property var uso: ({}) } }
    readonly property var dockApps: { const t = DesktopEntries.applications.values; return mem.orden.map(i => t.find(e => e.id === i)).filter(e => e && !raiz.ajena(e)) }
    function ajena(e) { return e.noDisplay || /polkit|screensaver|authentication/i.test(e.id) }   // dialogos del sistema: no son apps del dock
    readonly property var dockAbiertas: { const o = {}; for (const w of rec.ventanas) { const a = rec.app(w); if (a) o[a.id] = true } return o }
    readonly property string dockActual: { const w = rec.ventanas[0]; if (!w || w.act !== 1) return ""; const a = rec.app(w); return a && !ajena(a) ? a.id : "" }
    onDockActualChanged: if (dockActual) usa(dockActual)
    // minimizar: cada ventana sabe a qué icono del dock volar (lo lee picom.conf: _HYPER_ICONO = 20 + 2*puesto - iconos)
    readonly property var huecos: { const n = dockApps.length, o = {}; for (const w of rec.ventanas) { const a = rec.app(w), i = a ? dockApps.findIndex(e => e.id === a.id) : -1; o[w.id] = i < 0 ? 0 : 20 + 2 * i - n } return o }
    property var huecosPuestos: ({}); onHuecosChanged: { for (const w in huecos) if (huecosPuestos[w] !== huecos[w]) Lanza.ya(["xprop", "-id", "0x" + w, "-f", "_HYPER_ICONO", "32c", "-set", "_HYPER_ICONO", String(huecos[w])]); huecosPuestos = huecos }
    function usa(id) {
        const u = Object.assign({}, mem.uso); u[id] = Date.now(); let o = mem.orden.filter(x => { const e = DesktopEntries.byId(x); return !e || !ajena(e) })
        if (!o.includes(id)) { while (o.length > cuantas) o.pop(); if (o.length < cuantas) o.push(id); else { let v = 0; for (let i = 1; i < o.length; i++) if ((u[o[i]] || 0) < (u[o[v]] || 0)) v = i; o[v] = id } mem.orden = o }
        for (const x in u) if (!o.includes(x)) delete u[x]
        mem.uso = u; fdock.writeAdapter()
    }
    // ---- portapapeles: hasta 30 cosas copiadas, solo en memoria (las imagenes, en la carpeta temporal de la sesion)
    property var copias: []; property int ncopia: 0; property real calla: 0; property int vigente: 0   // vigente: cual de ellas sigue copiada ahora mismo
    Process { id: lee; property bool otra: false; command: [Quickshell.env("HOME") + "/.local/bin/hyper-copia"]; onExited: if (otra) { otra = false; running = true }
        stdout: StdioCollector { onStreamFinished: { const i = text.indexOf("\n"); if (i < 0) return; const q = text.slice(0, i), x = text.slice(i + 1); if (x.trim()) raiz.apunta(q === "img" ? { img: x.trim(), texto: "" } : { img: "", texto: x }) } } }
    function tira(l) { const f = l.filter(c => c.img).map(c => c.img); if (f.length) Lanza.ya(["rm", "-f", "--"].concat(f)) }
    function apunta(c) { const igual = copias.find(o => o.img === c.img && o.texto === c.texto); c.id = igual ? igual.id : ++ncopia; vigente = c.id; c.t = Date.now(); const l = [c].concat(copias.filter(o => o !== igual)); tira(l.slice(30)); copias = l.slice(0, 30) }
    function pegaCopia(i) { const c = copias[i], b = Quickshell.env("HOME") + "/.local/bin/hyper-inserta"; abierto = ""; if (!c) return
        if (c.id === vigente) { Lanza.ya([b, "-p"]); return }   // sigue siendo lo copiado: asi conserva el formato
        Lanza.ya(c.img ? [b, "-i", c.img] : [b, c.texto]) }
    // captura completa: la foto que ya hace el ayudante sirve de imagen; se guarda en segundo plano
    property string capturado: ""; property bool recortada: false
    function nombra() { const b = Quickshell.env("HOME") + "/Imágenes/Capturas/Captura " + Qt.formatDateTime(new Date(), "yyyy-MM-dd hh.mm.ss"); return capturado.startsWith(b) ? capturado.slice(0, -4) + "-2.png" : b + ".png" }   // dos en el mismo segundo no se pisan
    function guarda(z) { Lanza.ya([Quickshell.env("HOME") + "/.local/bin/hyper-guarda", Quickshell.env("XDG_RUNTIME_DIR") + "/hyperos/pantalla-" + esc.nfoto + ".ppm", capturado, z.width + ":" + z.height + ":" + z.x + ":" + z.y]); cap.abre(z) }
    function captura() {
        const f = nombra()
        if (!esc.fuera || espera) { Lanza.ya([Quickshell.env("HOME") + "/.local/bin/hyper-captura"]); return }
        capturado = f; espera = "captura"; sinFoto.restart()
        if (mini.viva) { mini.quita(); sinMini.restart() } else alt.write("foto\n")   // que la miniatura anterior no salga en la nueva
    }
    Timer { id: sinMini; interval: 60; onTriggered: alt.write("foto\n") }
    function ajustes(s) { abierto = ""; Lanza.ya([Quickshell.env("HOME") + "/.local/bin/hyper-ajustes", s]) }
    property var porLanzar: null; property var mitad: [0, ""]
    function abreApp(id) {   // desde el teclado: siempre una ventana nueva, con la misma animacion que el dock
        const a = DesktopEntries.byId(id); if (!a) { Lanza.ya(["gtk-launch", id]); return }
        if (id === "hyper-ajustes") { const w = rec.ventanas.find(q => { const e = rec.app(q); return e && e.id === id }); if (w) { alt.write("activa " + w.id + "\n"); return } }   // solo hay una: si ya esta abierta, se trae
        if (!esc.fuera || espera) { Lanza.app(a); return }
        const c = dock.centro(id); porLanzar = { a: a, x: c[0] + (esc.ancho - 560) / 2, y: c[1] + esc.alto - dock.implicitHeight }; espera = "abre"; alt.write("fotol\n"); sinFoto.restart()
    }
    // con una capa abierta: el icono pulsado crece hasta la ventana que ya existia
    // si ya se ve (no hay otra delante que la tape entera), crecer desde el boton la mostraria dos veces: se activa sin mas
    function aLaVista(w) { const v = rec.ventanas, i = v.indexOf(w); return !w.min && !v.slice(0, Math.max(0, i)).some(o => !o.min && o.gw && o.gx <= w.gx + 2 && o.gy <= w.gy + 2 && o.gx + o.gw >= w.gx + w.gw - 2 && o.gy + o.gh >= w.gy + w.gh - 2) }
    function traeDesde(ic, w, x, y) { if (w.min || !w.gw || !esc.vivo || aLaVista(w)) return false; lan.va(ic, x, y, rec.ventanas.length ? rec.ventanas[0].id : ""); esc.cambia("abre"); abierto = ""; lan.trae(w); return true }
    // Win+1..5: como en Windows, abre la app, la trae o la minimiza
    function teclaDock(i) {
        const a = dockApps[i]; if (!a || espera) return
        if (esc.fuera) { const c = dock.centro(a.id); tocaDock(a, c[0] + (esc.ancho - 560) / 2, c[1] + esc.alto - dock.implicitHeight, Qt.LeftButton); return }
        const w = rec.ventanas.find(q => { const e = rec.app(q); return e && e.id === a.id }); if (w && esc.modo === "recientes") { alt.write("activa " + w.id + "\n"); return } if (w && traeDesde(a.icon, w, dock.centro(a.id)[0] + (esc.ancho - 560) / 2, esc.alto - 40)) return; if (abierto) abierto = ""; else if (esc.modo === "recientes") alt.write("cancela\n"); if (w) { irA.id_ = w.id; irA.interval = 90; irA.restart() } else Lanza.app(a)
    }
    // Win+R: una web, una carpeta o una orden
    function ejecuta(t) {
        abierto = ""; const casa = Quickshell.env("HOME")
        if (/^(https?:\/\/|www\.)\S+$|^[\w-]+(\.[\w-]+)*\.(com|org|net|co|es|io|dev|edu|gov|tv|me|app)(\/\S*)?$/i.test(t)) Lanza.ya(["xdg-open", /^https?:/i.test(t) ? t : "https://" + t])
        else if (/^[~\/]/.test(t) && !/\s-/.test(t)) Lanza.ya(["sh", "-c", "if [ -d \"$1\" ]; then exec hyper-archivos \"$1\"; elif [ -x \"$1\" ]; then exec \"$1\"; elif [ -e \"$1\" ]; then exec xdg-open \"$1\"; else exec notify-send -i dialog-warning 'No existe' \"$1\"; fi", "_", t.replace(/^~/, casa)])
        else Lanza.ya(["sh", "-c", "cd; p=${1%% *}; command -v \"$p\" >/dev/null || exec notify-send -i dialog-warning 'No se encuentra la orden' \"$p\"; eval \"exec $1\"", "_", t])
    }
    property var porCerrar: []; Timer { id: cierraLas; interval: 260 * Tema.lento; onTriggered: { for (const w of raiz.porCerrar) alt.write("cierra " + w.id + "\n"); raiz.porCerrar = [] } }
    function tocaDock(a, x, y, boton) {
        const w = rec.ventanas.filter(q => { const e = rec.app(q); return e && e.id === a.id })
        if (boton === Qt.RightButton) { if (!esc.fuera || espera) return; men.app = a; men.ventanas = w; men.px = x; men.py = y; pedido = Date.now(); abierto = "menu"; return }
        if (w.length && boton !== Qt.MiddleButton) { if (w[0] === rec.ventanas[0] && w[0].act === 1) { alt.write((w.length > 1 ? "activa " + w[w.length - 1].id : "minimiza " + w[0].id) + "\n") } else if (!esc.fuera || espera || w[0].min || !w[0].gw) alt.write("activa " + w[0].id + "\n"); else { porLanzar = { a: a, x: x, y: y, w: w[0] }; espera = "abre"; alt.write("fototrae " + w[0].id + "\n"); sinFoto.restart() } return }
        if (!esc.fuera) { Lanza.app(a); return }
        porLanzar = { a: a, x: x, y: y }; espera = "abre"; alt.write("fotol\n"); sinFoto.restart()
    }
    Dock { id: dock; apps: raiz.dockApps; abiertas: raiz.dockAbiertas; actual: raiz.dockActual; globos: avi.sinLeer; oculto: !esc.fuera; plena: raiz.plena; onCajon: raiz.orden("cajon"); onRecientes: raiz.orden("recientes"); onToca: (a, x, y, b) => raiz.tocaDock(a, x + (esc.ancho - 560) / 2, y + esc.alto - dock.implicitHeight, b) }
    Timer { id: irA; property string id_: ""; interval: 90; onTriggered: alt.write("activa " + id_ + "\n") }
    Timer { id: sinFoto; interval: alt.running ? 1500 : 30;   // la foto llega en ~20 ms; con el equipo saturado es mejor esperar que entrar en negro
         onTriggered: raiz.llegaFoto(raiz.foto) }
    function entraRecientes(d, rapido) {
        espera = ""; const limpia = esc.fuera; if (abierto) abierto = ""
        esc.quieto = rapido; rec.entrada(d, limpia)
        if (limpia) esc.prepara(foto, "recientes"); else esc.cambia("recientes")
    }
    function finRecientes(i) { if (esc.modo !== "recientes") return; rec.acaba(i); if (!esc.vivo) esc.quieto = true }
    Escenario {
        id: esc; estado: est; llano: !lan.grande; llena: raiz.plena; hueco: rec.hueco; hayLinea: !raiz.plena && !dock.fuera; ayudante: alt.running; onMueve: d => alt.write(d ? "entra\n" : "sale\n"); onComprueba: alt.write("ve\n")
        onFoco: g => alt.write(g ? "foco\n" : "suelta\n")
        onLista: { if (raiz.pedido) { console.info("LATENCIA " + modo + " " + (Date.now() - raiz.pedido) + " ms"); raiz.pedido = 0 } if (modo === "abre" && raiz.porLanzar) { const p = raiz.porLanzar; raiz.porLanzar = null; lan.va(p.a.icon, p.x, p.y, rec.ventanas.length ? rec.ventanas[0].id : ""); if (p.w) lan.trae(p.w); else Lanza.app(p.a) } else if (modo === "captura") { if (!raiz.recortada) raiz.guarda(Qt.rect(0, 0, esc.ancho, esc.alto)); raiz.recortada = false } else if (modo === "mitad") mit.abre(raiz.mitad[0], rec.ventanas.filter(w => w.id !== raiz.mitad[1])); else if (modo === "recorte") rcr.abre(); else if (modo === "copias") cop.abre(); else if (modo === "menu") men.abre(); else if (modo === "emojis") emo.abre(); else if (modo === "cajon") caj.abre(); else if (modo === "control") con.abre(); else if (modo === "energia") ene.abre(); else if (modo === "avisos") avi.abre(); else if (modo === "recientes") rec.empieza() }
        onRetirada: { quieto = false; rec.suelta(); lan.para() }
        Recientes { id: rec; linea: esc.linea; sinLinea: raiz.plena; dockFijo: dock.fuera; globos: avi.sinLeer; apps: raiz.dockApps; abiertas: raiz.dockAbiertas; onLanza: a => { const w = rec.ventanas.find(q => { const e = rec.app(q); return e && e.id === a.id }); if (w) alt.write("activa " + w.id + "\n"); else { alt.write("cancela\n"); Lanza.app(a) } } dir: esc.dir; foto: esc.foto; activa: esc.modo === "recientes"; dentro: esc.vivo && activa; onPide: o => alt.write(o + "\n"); onTermina: ms => esc.cierra(ms); onAcabo: esc.ya() }
        Control { id: con; bt: azul; activa: esc.modo === "control" || esc.antes === "control"; vivo: esc.vivo && esc.modo === "control"; onFuera: raiz.abierto = ""
            vol: raiz.audio ? raiz.audio.volume : 0; mudo: raiz.audio ? raiz.audio.muted : false; bri: raiz.bri; onPonVol: x => raiz.vol(x); onPonBri: x => raiz.brillo(x); onEnergia: raiz.abierto = "energia"; onRecorta: { alt.write("sitios\n"); raiz.abierto = "recorte" } onCopiado: raiz.abierto = "copias"; onAjustes: s => raiz.ajustes(s)
            onApp: (i, x, y) => { const a = DesktopEntries.byId(i); if (!a) return; const w = rec.ventanas.find(q => { const e = rec.app(q); return e && e.id === i }); if (w) { if (raiz.traeDesde(a.icon, w, x, y)) return; raiz.abierto = ""; irA.id_ = w.id; irA.interval = 90; irA.restart(); return } lan.va(a.icon, x, y, rec.ventanas.length ? rec.ventanas[0].id : ""); esc.cambia("abre"); raiz.abierto = ""; Lanza.app(a) } }
        Avisos { id: avi; tinta: est.tinta; actual: esc.fuera ? raiz.dockActual : ""; activa: esc.modo === "avisos" || esc.antes === "avisos"; vivo: esc.vivo && esc.modo === "avisos"; paso: esc.vivo && esc.modo !== "avisos"; viene: esc.antes !== "" && esc.antes !== "avisos"; onFuera: raiz.abierto = ""; onControl: raiz.abierto = "control"; onAjustes: raiz.ajustes("notificaciones")
            onVentana: (k, n) => { const w = raiz.ventanaDe(k, n); if (!w) return; raiz.abierto = ""; irA.id_ = w.id; irA.restart() } }
        Energia { id: ene; activa: esc.modo === "energia" || esc.antes === "energia"; vivo: esc.vivo && esc.modo === "energia"; onFuera: raiz.abierto = "" }
        Cajon { id: caj; globos: avi.sinLeer; activa: esc.modo === "cajon" || esc.antes === "cajon"; vivo: esc.vivo && esc.modo === "cajon"; onFuera: raiz.abierto = ""
            onLanza2: (ic, x, y) => { lan.va(ic, x, y, rec.ventanas.length ? rec.ventanas[0].id : ""); esc.cambia("abre"); raiz.abierto = "" }
            onAjuste: (r, x, y) => { const a = DesktopEntries.byId("hyper-ajustes"), w = rec.ventanas.find(q => { const e = rec.app(q); return e && e.id === "hyper-ajustes" }); if (!w) { lan.va(a ? a.icon : "", x, y, rec.ventanas.length ? rec.ventanas[0].id : ""); esc.cambia("abre") } raiz.ajustes(r) }
            onEjecuta: t => raiz.ejecuta(t)
            onWeb: t => { Lanza.ya(["xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(t)]); raiz.abierto = "" }
            onCopia: t => { Lanza.ya(["sh", "-c", "printf %s \"$1\" | xclip -selection clipboard -in", "sh", t]); raiz.abierto = "" } }
        Emojis { id: emo; libre: esc.fuera; activa: esc.modo === "emojis" || esc.antes === "emojis"; vivo: esc.vivo && esc.modo === "emojis"; onFuera: raiz.abierto = ""; onCopias: raiz.abierto = "copias"; onElige: x => { raiz.calla = Date.now() + 1500; Lanza.ya([Quickshell.env("HOME") + "/.local/bin/hyper-inserta", "-e", x]) } }
        Copias { id: cop; copias: raiz.copias; activa: esc.modo === "copias" || esc.antes === "copias"; vivo: esc.vivo && esc.modo === "copias"; onFuera: raiz.abierto = ""; onEmojis: raiz.abierto = "emojis"; onPega: i => raiz.pegaCopia(i)
            onBorra: i => { const c = raiz.copias[i]; raiz.tira([c]); raiz.copias = raiz.copias.filter(o => o !== c) } onLimpia: { raiz.tira(raiz.copias); raiz.copias = []; raiz.abierto = "" } }
        MenuDock { id: men; nombre: rec.nombre; activa: esc.modo === "menu" || esc.antes === "menu"; vivo: esc.vivo && esc.modo === "menu"; onFuera: raiz.abierto = ""
            function crece(f) { lan.va(app.icon, px, py, rec.ventanas.length ? rec.ventanas[0].id : ""); esc.cambia("abre"); raiz.abierto = ""; f() }
            onNueva: crece(() => Lanza.app(app)); onAccion: a => { if (/window/.test(a.id)) crece(() => Lanza.app(a)); else { raiz.abierto = ""; Lanza.app(a) } }
            onTrae: w => { if (w === rec.ventanas[0] && w.act === 1) { raiz.abierto = ""; return } if (raiz.traeDesde(app.icon, w, px, py)) return; raiz.abierto = ""; irA.id_ = w.id; irA.interval = 90; irA.restart() }
            onCierra: ws => { raiz.porCerrar = ws; raiz.abierto = ""; cierraLas.restart() } }
        Recorte { id: rcr; activa: esc.modo === "recorte" || esc.antes === "recorte"; vivo: esc.vivo && esc.modo === "recorte"; foto: esc.foto; onFuera: raiz.abierto = ""
            onToma: z => { raiz.capturado = raiz.nombra(); raiz.recortada = true; esc.foco(false); esc.cambia("captura"); raiz.abierto = ""; raiz.guarda(z) } }
        Captura { id: cap; activa: esc.modo === "captura"; foto: esc.foto; onLista: { mini.muestra(esc.foto.source, raiz.capturado, cap.mw, cap.mh, cap.uv); esc.cierra(90) } }
        Mitad { id: mit; linea: !raiz.plena; dir: esc.dir; activa: esc.modo === "mitad"; vivo: esc.vivo && activa; app: rec.app; nombre: rec.nombre; onTermina: ms => esc.cierra(ms); onPide: o => alt.write(o + "\n") }
        Lanzador { id: lan; dir: esc.dir; activa: esc.modo === "abre"; onTermina: ms => esc.cierra(ms); onPide: o => alt.write(o + "\n") }
    }
    Miniatura { id: mini }
    // ---- barra de estado
    function ventanaDe(k, n) { const b = [k.toLowerCase(), n.toLowerCase()]; return rec.ventanas.find(x => { const c = x.clase.toLowerCase(), i = x.inst.toLowerCase(); return c && b.some(s => s === c || s === i || s.replace(/ /g, "-") === c || s.split(".").pop() === c) }) }
    readonly property var alFrente: { const w = rec.ventanas[0]; return w && w.act === 1 && !w.min ? w : null }
    EstadoBarra { id: est; bt: azul; llena: raiz.plena; hayVentana: raiz.alFrente !== null; sinLeer: avi.sinLeer }
    Franja { id: franja; e: est; onToca: q => { if (q === "media" || q === "puntos") gota.abre(q); else { gota.cierra(); raiz.orden(q === "estado" ? "control" : "avisos") } } }
    Gota { id: gota; e: est; vista: franja.vista; entera: { const w = raiz.alFrente; return !!w && w.gw >= esc.ancho - 2 && w.gh >= esc.alto - Tema.barra - 4 } onRecogida: o => alt.write(o); onVigila: si => alt.write("vigila " + (si ? 1 : 0) + "\n"); onAjustes: s => raiz.ajustes(s)
        onSuya: m => { const w = raiz.ventanaDe(m.desktopEntry || m.identity, m.identity); if (w) alt.write("activa " + w.id + "\n") }
        onVentana: q => { const w = raiz.alFrente; if (!w) return; alt.write((q === "cierra" ? "cierra " + w.id : q === "entera" ? (entera ? "abajo" : "arriba") : "lado " + w.id + (q === "derecha" ? " 1" : " 0")) + "\n") } }
    Isla { id: isla; aparatos: azul.lista }
    // el primer valor de UPower al arrancar no es un cambio
    property bool enchufable: false; Timer { interval: 8000; running: true; onTriggered: raiz.enchufable = true }
    // un aparato Bluetooth se conecta o se va (con el centro de control abierto ya se ve alli)
    Azul { id: azul; onCambia: (si, d) => { if (raiz.enchufable && raiz.abierto !== "control") isla.azul(si, d) } }
    Connections { target: UPower; function onOnBatteryChanged() { if (raiz.enchufable && UPower.displayDevice.isLaptopBattery) isla.carga(!UPower.onBattery, UPower.displayDevice.percentage) } }
    // un corte de menos de 3 s no se cuenta; con el centro de control abierto ya lo dice su ficha
    readonly property string redDe: con.red && con.red.name ? con.red.name : ""; property string redVista: ""; onRedDeChanged: calmaRed.restart()
    Timer { id: calmaRed; interval: raiz.redDe ? 700 : 3000; onTriggered: { if (raiz.redDe === raiz.redVista) return; raiz.redVista = raiz.redDe; if (raiz.enchufable && raiz.abierto !== "control") isla.wifi(raiz.redDe) } }
    Osd { id: osd; silencio: con.dnd; onActivaChanged: if (activa && tipo === "vol") con.mira(); onCambia: (t, x) => t === "vol" ? raiz.vol(x) : raiz.brillo(x)
        onCalla: { if (raiz.audio) { raiz.audio.muted = !raiz.audio.muted; mudo = raiz.audio.muted } } onSilencia: con.silencia(); onMas: raiz.abierto = "control" }
}
