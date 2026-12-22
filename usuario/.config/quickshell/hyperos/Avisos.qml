// Cortina de notificaciones: la hora de la barra crece mientras el fondo toma color y luego cae el resto en cascada
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
Item {
    id: a
    property bool activa: false; property bool vivo: false; property color tinta: Tema.texto   // tinta: color de la hora en la barra, de donde sale
    signal ajustes(); signal fuera(); signal control(); signal ventana(string clave, string nombre)
    anchors.fill: parent; visible: activa
    property var grupos: []; property var abiertos: ({}); property int sel: -1; property bool limpia: false; property string yendo: ""
    readonly property int px: Math.round((width - 614) / 2)
    readonly property var media: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    readonly property string base: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/xfce4/notifyd/log.sqlite"
    function abre() { sel = -1; limpia = false; yendo = ""; abiertos = {}; lista.positionViewAtBeginning(); teclas.forceActiveFocus(); marca.restart() }
    // el historial se lee cuando cambia, no al abrir: asi la animacion no compite con nada
    FileView { path: a.base; watchChanges: true; preload: false; printErrors: false; onFileChanged: relee.restart() }
    Timer { id: relee; interval: 350; onTriggered: if (a.activa && !a.vivo) restart(); else if (!a.yendo && !a.limpia) lee.running = true }
    Timer { id: marca; interval: 1100; onTriggered: leidas.running = true }
    Component.onCompleted: lee.running = true
    Timer { running: a.activa && a.vivo; interval: 2500; repeat: true; onTriggered: if (!a.yendo && !a.limpia) lee.running = true }
    // ---- historial del demonio de notificaciones
    function plano(t) { return (t || "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&apos;|&#39;/g, "'").replace(/&amp;/g, "&").trim() }
    function hace(t) { const s = Date.now() / 1000 - t; return s < 60 ? "ahora" : s < 3600 ? Math.floor(s / 60) + " min" : s < 86400 ? Math.floor(s / 3600) + " h" : Math.floor(s / 86400) + " d" }
    Process {
        id: lee; command: ["sqlite3", "-json", "-readonly", a.base, "select id, timestamp as t, app_id, app_name, icon_id, summary, body, is_read as leido from notifications order by timestamp desc limit 60"]
        stdout: StdioCollector { onStreamFinished: {
            let f = []; try { f = text.trim() ? JSON.parse(text) : [] } catch (e) { return }
            const m = {}, g = []
            for (const n of f) {
                const k = n.app_id || n.app_name || "sistema"
                if (!m[k]) { const d = DesktopEntries.heuristicLookup(k) || DesktopEntries.applications.values.find(e => [k.toLowerCase(), (n.app_name || k).toLowerCase()].includes(e.name.toLowerCase())) || null; m[k] = { id: k, de: d ? d.id : "", app: d ? d.name : (n.app_name || k) === "notify-send" ? "Sistema" : n.app_name || k, icono: d ? d.icon : (n.icon_id || "").startsWith("/") ? "" : n.icon_id || "", foto: (n.icon_id || "").startsWith("/") ? "file://" + n.icon_id : "", filas: [] }; g.push(m[k]) }
                m[k].filas.push({ id: n.id, nuevo: !n.leido, t: n.t > 1e14 ? n.t / 1e6 : n.t > 1e11 ? n.t / 1e3 : n.t, titulo: a.plano(n.summary), texto: a.plano(n.body).replace(/\s*\n\s*/g, "\n") })
            }
            if (JSON.stringify(g) !== JSON.stringify(a.grupos)) a.grupos = g } }
    }
    // avisos sin leer por app, para el globo rojo de su icono; entrar en la app tambien los da por vistos
    property var vistos: ({}); property string actual: ""; onActualChanged: ve(); onGruposChanged: ve()
    function ve() { if (!actual || !grupos.some(g => g.de === actual)) return; const v = Object.assign({}, vistos); v[actual] = Date.now() / 1000; vistos = v }
    readonly property var sinLeer: { const r = {}; for (const g of grupos) if (g.de) { const n = g.filas.filter(f => f.nuevo && f.t > (vistos[g.de] || 0)).length; if (n) r[g.de] = (r[g.de] || 0) + n } return r }
    function llama(metodo, arg) { return ["gdbus", "call", "--session", "--dest", "org.xfce.Notifyd", "--object-path", "/org/xfce/Notifyd", "--method", "org.xfce.Notifyd.Log." + metodo].concat(arg ? [arg] : []) }
    Process { id: leidas; command: a.llama("MarkAllRead") }
    Process { id: quita; onExited: { a.yendo = ""; a.limpia = false; lee.running = true } }
    property var cola: []
    function borra(g) { if (!g || yendo || limpia) return; yendo = g.id; cola = llama("Delete", "[" + g.filas.map(x => "'" + x.id.replace(/[^\w-]/g, "") + "'").join(",") + "]"); pausa.interval = 230; pausa.restart() }
    function borraTodo() { if (!grupos.length || yendo || limpia) return; limpia = true; cola = llama("Clear"); pausa.interval = 260 + Math.min(6, grupos.length) * 40; pausa.restart() }
    Timer { id: pausa; onTriggered: { a.grupos = a.limpia ? [] : a.grupos.filter(g => g.id !== a.yendo); quita.command = a.cola; quita.running = true } }
    function despliega(g) { const o = Object.assign({}, abiertos); o[g.id] = !o[g.id]; abiertos = o }
    function va(g) { if (g) a.ventana(g.id, g.app) }
    Item { id: teclas; focus: true; Keys.onPressed: e => {
        const n = a.grupos.length, g = a.grupos[a.sel]; e.accepted = true
        if (e.key === Qt.Key_Escape) a.fuera()
        else if (e.key === Qt.Key_Tab) a.control()
        else if (e.key === Qt.Key_Down && n) { a.sel = Math.min(n - 1, a.sel + 1); lista.positionViewAtIndex(a.sel, ListView.Contain) }
        else if (e.key === Qt.Key_Up && n) { a.sel = Math.max(0, a.sel - 1); lista.positionViewAtIndex(a.sel, ListView.Contain) }
        else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) a.borraTodo()
        else if (e.key === Qt.Key_Delete) a.borra(g)
        else if (e.key === Qt.Key_Space || e.key === Qt.Key_Right || e.key === Qt.Key_Left) { if (g) a.despliega(g) }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) a.va(g)
        else e.accepted = false } }
    MouseArea { anchors.fill: parent; onClicked: a.fuera() }

    // ---- primera mitad: solo la hora, que crece desde la barra
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    readonly property real h: hh.val; Resorte { id: hh; meta: a.vivo || a.paso ? 1 : 0; z: 1; entra: .5; sale: .32 }
    // entre capas (avisos <-> control) la hora no viaja a la barra, que esta tapada: se funde en su sitio
    property bool paso: false; property bool viene: false; Resorte { id: pas; meta: a.paso ? 0 : 1; z: 1; entra: .34; sale: .2 }
    onVivoChanged: if (vivo && viene) { hh.salta(1); pas.va(0, 1) } else if (vivo) pas.salta(1)
    Text {
        id: hora; opacity: pas.val * Math.min(1, a.h * 2.2); transformOrigin: Item.TopLeft; x: 24 + (a.px - 24) * a.h; y: a.y0 + (20 - a.y0) * a.h; scale: a.s0 + (1 - a.s0) * a.h; layer { enabled: a.h !== 1; smooth: true; mipmap: true }
        text: Tema.hora(reloj.date); color: Tema.texto; font { family: Tema.letra; pixelSize: 46; weight: Font.Light }
    }
    // sale con el grosor de la barra y se afina al crecer
    readonly property real s0: 15 / 46; readonly property real y0: (Tema.barra - hora.implicitHeight * s0) / 2
    Text { visible: opacity > 0; opacity: pas.val * Math.max(0, 1 - a.h * 1.8); transformOrigin: Item.TopLeft; x: hora.x; y: hora.y; scale: hora.scale; layer { enabled: true; smooth: true; mipmap: true } text: hora.text; color: a.tinta; font { family: Tema.letra; pixelSize: 46; weight: Font.DemiBold; features: ({ "tnum": 1 }) } }
    component Turno: Item { id: tu; property int fila: 0; readonly property real k: tk.val; Resorte { id: tk; meta: a.vivo ? 1 : 0; retraso: 170 + Tema.turno(tu.fila); entra: .46; sale: .22 } opacity: k; transform: Translate { y: -14 * (1 - tu.k) } }
    Turno { x: a.px; y: 76; width: 614; height: 24
        Text { x: 2; text: Qt.locale("es_CO").toString(reloj.date, "ddd, d 'de' MMM"); color: Tema.texto; font { family: Tema.letra; pixelSize: 15 } }
        Vivo { id: aju; anchors.right: parent.right; anchors.rightMargin: 8; icono: "notification_settings"; gesto: "campana"; tam: 22; lleno: false; color: mc.containsMouse ? Tema.texto : "#c8c8ca"; Behavior on color { ColorAnimation { duration: 160 } } Hunde { id: hc; zona: mc; a: .86 } scale: hc.val; layer { enabled: hc.val !== 1; smooth: true }
            MouseArea { id: mc; hoverEnabled: true; anchors { fill: parent; margins: -8 } onClicked: { aju.haz(); a.fuera(); a.ajustes() } } } }
    Suave { id: vac; meta: a.grupos.length ? 0 : 1; dur: .42; durBaja: .2; vale: a.vivo; onLlego: if (val === 1) camp.haz() }   // al quedarse vacia, la campana se mece una vez
    Turno { fila: 2; visible: vac.val > 0; x: a.px; y: 330 + 10 * (1 - vac.val); width: 614; height: 100
        Item { anchors.fill: parent; opacity: vac.val
            Vivo { id: camp; anchors.horizontalCenter: parent.horizontalCenter; icono: "notifications"; gesto: "campana"; tam: 44; color: "#5a5a5e" }
            Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 58 } text: "Sin notificaciones"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } } } }
    ListView {
        id: lista; x: a.px; y: 116; width: 614; height: a.height - 116; spacing: 9; cacheBuffer: 900; bottomMargin: 40; clip: true; boundsBehavior: Flickable.DragOverBounds
        model: Modelo { lista: a.grupos }
        displaced: Transition { Curva { property: "y"; duration: 420 } }
        add: Transition { NumberAnimation { property: "llega"; from: 0; to: 1; duration: 260 } }   // no «opacity»: pisaria la cascada
        header: Item { width: 614; height: a.media ? 203 : 0; Behavior on height { enabled: a.vivo; Curva { duration: 400 } } visible: a.media !== null
            Turno { fila: 1; width: 614; height: 194; Musica { anchors.fill: parent; media: a.media; corre: a.vivo; onToca: a.ventana(a.media.desktopEntry || a.media.identity, a.media.identity) } } }
        delegate: Item {
            id: g; required property var modelData; required property int index
            readonly property bool varias: modelData.filas.length > 1; readonly property bool abierto: a.abiertos[modelData.id] === true
            readonly property real k: gk.val; Resorte { id: gk; meta: a.vivo ? 1 : 0; retraso: 170 + Tema.turno(g.index + (a.media ? 2 : 1)); entra: .46; sale: .22 }
            readonly property real ido: gi.val; Resorte { id: gi; meta: a.yendo === modelData.id || a.limpia ? 1 : 0; z: 1; entra: .24; retraso: a.limpia ? Tema.turno(g.index) * .7 : 0 }
            property real llega: 1; width: 614; height: cont.height + 30; opacity: k * (1 - ido) * llega * (1 - .6 * Math.min(1, Math.abs(tira.val) / 380))
            // arrastrar hacia un lado la quita, como en la tablet; si no se llega (o no se lanza), vuelve a su sitio
            property int lado: 1; Suave { id: tira; dur: .34 }
            DragHandler { id: dr; target: null; yAxis.enabled: false; dragThreshold: 9; grabPermissions: PointerHandler.CanTakeOverFromAnything
                onActiveTranslationChanged: if (active) { const x = activeTranslation.x; g.lado = x < 0 ? -1 : 1; tira.salta(x); tira.vel = centroid.velocity.x }
                onActiveChanged: { if (active) return; const v = tira.vel, x = tira.val; if (Math.abs(x) > 6 && Math.abs(x + v * .16) > 210 && (x + v * .16) * x > 0 && !a.yendo && !a.limpia) a.borra(g.modelData); else { tira.meta = 0; tira.vel = v * .4; tira.arranca() } } }
            Behavior on height { id: crece; enabled: a.vivo; Curva { id: ch; duration: 400 } }
            transform: Translate { x: tira.val + g.lado * 180 * g.ido; y: -14 * (1 - g.k) }
            Rectangle {
                id: caja; width: parent.width; height: parent.height; radius: 24; clip: ch.running; Hunde { id: ha; zona: zona; a: .98 } scale: ha.val; layer { enabled: ha.val !== 1; smooth: true } color: a.sel === g.index ? "#2a2a2c" : zona.containsMouse ? "#1f1f21" : "#171717"; Behavior on color { ColorAnimation { duration: 160 } }
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => e.button === Qt.MiddleButton ? a.borra(g.modelData) : a.va(g.modelData) }
                Dibujo { id: dib; visible: g.modelData.icono !== "" && !falta; x: 16; y: 14; width: 32; height: 32; lado: 32; nombre: g.modelData.icono }
                Rectangle { visible: !dib.visible; x: 17; y: 15; width: 30; height: 30; radius: 15; color: Tema.azul; Simbolo { anchors.centerIn: parent; text: "notifications"; tam: 18 } }
                Column {
                    id: cont; x: 62; y: 15; width: 484; spacing: g.varias ? 7 : 3
                    Text { width: parent.width; elide: Text.ElideRight; color: g.varias ? "#b0b0b4" : Tema.texto; font { family: Tema.letra; pixelSize: g.varias ? 13 : 16; weight: g.varias ? Font.Normal : Font.Medium } topPadding: g.varias ? 4 : 0; textFormat: Text.PlainText
                        text: (g.varias ? g.modelData.app + "  •  " + g.modelData.filas.length : g.modelData.filas[0].titulo) + "  •  " + a.hace(g.modelData.filas[0].t) }
                    Text { visible: !g.varias && text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: g.abierto ? 12 : 2; elide: Text.ElideRight; text: g.modelData.filas[0].texto; color: "#c4c4c8"; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 14 } }
                    Repeater { model: g.varias ? g.modelData.filas.slice(0, g.abierto ? 12 : 2) : []
                        Flow { id: fl; required property var modelData; required property int index; opacity: a.vivo ? 0 : 1; SequentialAnimation on opacity { running: a.vivo; PauseAnimation { duration: Math.min(5, fl.index) * 40 } NumberAnimation { to: 1; duration: 240; easing.type: Easing.OutQuad } } width: 484; spacing: g.abierto ? 2 : 6   // cerrado: remitente y texto en una linea, como en la tablet
                            Text { width: g.abierto ? fl.width : Math.min(implicitWidth, fl.width * .6); elide: Text.ElideRight; color: Tema.texto; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 15; weight: Font.Medium } text: parent.modelData.titulo + (g.abierto ? "  •  " + a.hace(parent.modelData.t) : "") }
                            Text { visible: text !== ""; width: g.abierto ? fl.width : fl.width - 7 - Math.min(fl.width * .6, fl.children[0].implicitWidth); wrapMode: g.abierto ? Text.Wrap : Text.NoWrap; maximumLineCount: g.abierto ? 6 : 1; elide: Text.ElideRight; color: "#c4c4c8"; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 15 } text: g.abierto ? parent.modelData.texto : parent.modelData.texto.replace(/\n/g, " ") } } }
                }
                Rectangle { anchors { right: parent.right; rightMargin: 16 } y: 17; width: 26; height: 26; radius: 13; color: "#333336"; Hunde { id: hf; zona: mf; a: .84 } scale: hf.val; layer { enabled: hf.val !== 1; smooth: true }
                    Simbolo { anchors.centerIn: parent; text: "keyboard_arrow_down"; tam: 20; rotation: g.abierto ? 180 : 0; Behavior on rotation { Curva { duration: 400 } } layer { enabled: rotation > 0; smooth: true } }
                    MouseArea { id: mf; anchors { fill: parent; margins: -6 } onClicked: a.despliega(g.modelData) } }
            }
        }
    }
    Turno { fila: 4; visible: vac.val < 1; x: a.px + 614 + 150; y: a.height / 2 - 24; width: 48; height: 48
        Rectangle { anchors.fill: parent; radius: 24; opacity: 1 - vac.val; Hunde { id: hx; zona: bt; a: .9 } scale: hx.val * (1 - .2 * vac.val); layer { enabled: hx.val !== 1 || vac.running; smooth: true } color: bt.containsMouse ? "#3c3c40" : "#2e2e31"; Behavior on color { ColorAnimation { duration: 160 } } Vivo { id: equis; anchors.centerIn: parent; icono: "close"; gesto: "gira"; durada: .42; tam: 24 }
            MouseArea { id: bt; anchors.fill: parent; hoverEnabled: true; onClicked: { equis.haz(); a.borraTodo() } } } }
}
