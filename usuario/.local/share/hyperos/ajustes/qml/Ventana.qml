import QtQuick
import QtQuick.Window
import Hyper
import "."
import "Indice.js" as I
Window { id: win
    property string inicio; width: Sis.recuerdo("ancho", 1120); height: Sis.recuerdo("alto", 700); minimumWidth: 640; minimumHeight: 420; color: Tema.fondo; title: "Ajustes"
    readonly property int izq: Math.max(236, Math.min(374, Math.round(width * .334)))
    // ---- a donde se va: pila de {ruta, datos}; la primera es siempre una seccion
    property var pila: []; readonly property var cima: pila.length ? pila[pila.length - 1] : ({ ruta: "" }); readonly property string seccion: cima.ruta.split("/")[0]; property string resaltar: ""; property int cual: 0; readonly property var pag: (cual === 0 ? a : b).item
    function ve(s, datos) { const o = I.resuelve(s); if (!o) { console.warn("no existe la sección", s); return } abre(o.ruta, o.clave, datos) }
    // bajar un nivel desliza la pagina desde la derecha; volver, al reves; cambiar de seccion funde
    property int rumbo: 0
    function abre(ruta, clave, datos) {
        const n0 = pila.length, s0 = seccion
        if (elige.abierto) elige.cierra(); const pa = ruta.split("/")[0]; resaltar = clave || ""; if (cima.ruta === ruta && !datos) { if (pag && !carga.pide) resalta(); return }
        if (ruta === pa) pila = [{ ruta: ruta }]; else if (seccion === pa) { const i = pila.findIndex(x => x.ruta === ruta); pila = (i > 0 ? pila.slice(0, i) : pila).concat([{ ruta: ruta, datos: datos }]) } else pila = [{ ruta: pa }, { ruta: ruta, datos: datos }]; rumbo = seccion === s0 ? Math.sign(pila.length - n0) : 0; carga.pide = true; carga.restart() }
    function dentro(ruta, datos) { rumbo = 1; pila = pila.concat([{ ruta: ruta, datos: datos }]); carga.pide = true; carga.restart() }
    function atras() { if (pila.length < 2) return false; pila = pila.slice(0, -1); resaltar = ""; if (detalle.devuelve()) return true; rumbo = -1; carga.pide = true; carga.restart(); return true }
    function resalta() { if (resaltar && pag && pag.resalta) { if (!pag.resalta(resaltar)) console.warn("FALTA la fila", cima.ruta + ":" + resaltar); resaltar = "" } }
    Timer { id: carga; property bool pide: false; interval: 0; onTriggered: { const o = win.cual === 0 ? b : a, c = win.cima; o.corta(); o.nueva = true; o.asynchronous = win.visible && win.pag !== null; o.setSource("secciones/" + I.sec[c.ruta].q + ".qml", { dentro: win.pila.length > 1, datos: c.datos || ({}) }) } }
    function llego(o) { const v = win.cual === 0 ? a : b, primera = !win.pag, foco = dentroDe(win.activeFocusItem, v); win.cual = o === a ? 0 : 1; carga.pide = false; o.corta(); o.opacity = 1; o.item.vuelve.connect(win.atras); if (primera) o.item.numera(); else if (rumbo && !Tema.quieto) { o.item.numera(); detalle.desliza(o, v) } else { o.item.entra(); v.sale() } if (foco) teclas.forceActiveFocus(); if (resaltar) tras.restart() }
    Timer { id: tras; interval: 340; onTriggered: win.resalta() }
    onSeccionChanged: if (pag) Qt.callLater(lista.enfocada)   // si se abre desde fuera, su fila queda a la vista
    onCimaChanged: calma.restart()
    Timer { id: calma; interval: 3500; onTriggered: { gc(); Sis.recorta() } }   // al dejar de moverse por las paginas suelta lo que ya no usa
    // ---- servicios que solo trabajan con su pagina a la vista
    readonly property bool verRed: Sis.visible && (seccion === "wifi" || seccion === "conexiones"); onVerRedChanged: Red.mira(verRed)
    readonly property bool verBt: Sis.visible && seccion === "bluetooth"; onVerBtChanged: Bt.mira(verBt)
    readonly property bool verSon: Sis.visible && seccion === "sonido"; onVerSonChanged: Sonido.mira(verSon)
    Component.onCompleted: { const o = I.resuelve(inicio || "wifi") || { ruta: "wifi", clave: "" }; resaltar = o.clave; pila = o.ruta.includes("/") ? [{ ruta: o.ruta.split("/")[0] }, { ruta: o.ruta }] : [{ ruta: o.ruta }]; carga.triggered(); if (I.orden.indexOf(seccion) > 5) Qt.callLater(lista.enfocada) }
    onClosing: { if (Pantalla.cuenta > 0) Pantalla.revierte(); if (visibility === Window.Windowed) { Sis.recuerda("ancho", width); Sis.recuerda("alto", height) } }
    // ---- lo que usan las paginas
    function elige_(item, ops, actual, f) { elige.abre(item, ops, actual, f) } function pregunta(o) { dialogo.abre(o) } function avisa(t, mal) { aviso.muestra(t, mal) }
    property alias dialogo: dialogo
    Connections { target: Sis; function onAviso(t, e) { aviso.muestra(t, e) } }
    Connections { target: Bt; function onPide(tipo, nombre, codigo) { const f = tipo === "codigo" || tipo === "clave"
        dialogo.abre({ titulo: f ? "Escribe el código de «" + nombre + "»" : tipo === "permiso" ? "¿Permitir que «" + nombre + "» se conecte?" : "Emparejar con «" + nombre + "»", texto: tipo === "confirma" ? "Comprueba que el otro dispositivo muestre este mismo código." : tipo === "muestra" ? "Escribe este código en el otro dispositivo y pulsa Intro." : "", codigo: codigo, campos: f ? [{ id: "c", pista: "Código" }] : [], alCerrar: () => Bt.responde(false),
            botones: tipo === "muestra" ? [{ t: "Cancelar", f: () => { Bt.responde(false) } }] : [{ t: "Cancelar" }, { t: f ? "Aceptar" : tipo === "permiso" ? "Permitir" : "Emparejar", azul: true, f: d => { Bt.responde(true, d.c || "") } }] }) }
        function onNoPide() { if (dialogo.abierto && dialogo.d.codigo !== undefined) dialogo.listo() } }
    Connections { target: Pantalla; function onCuentaCambia() { if (Pantalla.cuenta > 0) { if (!dialogo.abierto) dialogo.abre({ titulo: "¿Se ve bien?", texto: "Si no respondes, la pantalla vuelve sola a como estaba.", codigo: String(Pantalla.cuenta), firme: true, foco: 0, alCerrar: () => Pantalla.revierte(), botones: [{ t: "Volver", f: () => { Pantalla.revierte() } }, { t: "Conservar", azul: true, f: () => { Pantalla.conserva() } }] }); else dialogo.codigo = String(Pantalla.cuenta) } else if (dialogo.abierto && dialogo.d.firme) dialogo.listo() } }
    // ---- teclado
    function dentroDe(i, p) { while (i) { if (i === p) return true; i = i.parent } return false }
    function foco(n) { Tema.teclado = true; if (pag.paso) { pag.paso(n); return } let i = activeFocusItem; const mio = dentroDe(i, pag); i = mio ? i.nextItemInFocusChain(n > 0) : pag.nextItemInFocusChain(true); if (i && dentroDe(i, pag)) { i.forceActiveFocus(Qt.TabFocusReason); if (dentroDe(i, pag.rollo.contentItem)) pag.rollo.muestra(i) } else if (mio) pag.rollo.lleva(n > 0 ? pag.rollo.tope : 0) }
    Item { id: raiz; anchors.fill: parent; focus: true
        Keys.onPressed: e => { const enP = win.dentroDe(win.activeFocusItem, detalle), t = e.key; e.accepted = true
            if (t === Qt.Key_F && e.modifiers & Qt.ControlModifier) { if (win.pag && win.pag.campo && enP) win.pag.campo.enfoca(); else lista.enfocaBusca() } else if ((t === Qt.Key_W || t === Qt.Key_Q) && e.modifiers & Qt.ControlModifier) win.close()
            else if (t === Qt.Key_Escape || (t === Qt.Key_Left && e.modifiers & Qt.AltModifier) || t === Qt.Key_Back) { if (!enP && lista.limpia()) return; if (!win.atras() && enP) { Tema.teclado = true; lista.forceActiveFocus() } }
            else if (t === Qt.Key_Tab || t === Qt.Key_Backtab) { if (enP && t === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier)) win.foco(1); else if (enP) { Tema.teclado = true; lista.forceActiveFocus() } else win.foco(1) }
            else if (t === Qt.Key_Down || t === Qt.Key_Up) { const n = t === Qt.Key_Down ? 1 : -1; Tema.teclado = true; if (enP) win.foco(n); else lista.sube(n) }
            else if (t === Qt.Key_PageDown || t === Qt.Key_PageUp) { const r = enP && win.pag ? win.pag.rollo : lista.rollo; r.lleva(r.contentY + (t === Qt.Key_PageDown ? 1 : -1) * r.height * .85) }
            else if (!enP && (t === Qt.Key_Return || t === Qt.Key_Enter)) lista.acepta(); else if (!enP && t === Qt.Key_Right) win.foco(1); else if (enP && t === Qt.Key_Left) { Tema.teclado = true; lista.forceActiveFocus() }
            else if (!enP && e.text.length === 1 && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier))) { lista.enfocaBusca(); lista.campo.entrada.insert(0, e.text) } else e.accepted = false }
        Item { id: teclas }
        Lista { id: lista; width: win.izq; height: parent.height; focus: true; actual: win.seccion; onVa: (r, c) => win.abre(r, c); onEntra: win.foco(1) }
        Rectangle { x: win.izq; width: 1; height: parent.height; color: Tema.linea }
        Item { id: detalle; x: win.izq + 1; width: parent.width - x; height: parent.height; clip: desl
            property bool desl: false; property real av: 1; property var alta: null; property var baja: null   // av: 0 = arriba el nivel anterior, 1 = arriba el nuevo
            function acaba() { if (!desl) return; pasa.stop(); desl = false; const v = win.cual === 0 ? b : a; v.opacity = 0; if (!v.nueva) v.source = "" }
            function desliza(o, v) { alta = win.rumbo > 0 ? o : v; baja = win.rumbo > 0 ? v : o; av = win.rumbo > 0 ? 0 : 1; desl = true; pasa.to = win.rumbo > 0 ? 1 : 0; pasa.restart() }
            // volver a mitad de camino: da la vuelta desde donde esta, sin cargar nada
            function devuelve() { if (!desl || win.rumbo < 1 || carga.pide || !baja.item) return false; win.rumbo = -1; win.cual = baja === a ? 0 : 1; pasa.stop(); pasa.to = 0; pasa.start(); return true }
            Curva { id: pasa; target: detalle; property: "av"; dura: 440 * Tema.lento; onFinished: detalle.acaba() }
            Rectangle { z: 2; anchors.fill: parent; color: "#000000"; visible: detalle.desl; opacity: .5 * detalle.av }
            Rectangle { z: 3; x: detalle.width * (1 - detalle.av); width: parent.width; height: parent.height; color: Tema.fondo; visible: detalle.desl; Rectangle { x: -1; width: 1; height: parent.height; color: Tema.linea } }
            component Hueco: Loader { id: h; z: !detalle.desl ? 0 : h === detalle.alta ? 4 : 1; transform: Translate { x: !detalle.desl ? 0 : h === detalle.alta ? detalle.width * (1 - detalle.av) : -detalle.width * .25 * detalle.av }
                 property bool nueva: false; anchors.fill: parent; enabled: win.cual === (h === a ? 0 : 1); visible: opacity > 0; onLoaded: if (nueva) { nueva = false; win.llego(h) } function sale() { fuera.restart() } function corta() { fuera.stop(); if (detalle.desl) detalle.acaba(); opacity = 0 } onStatusChanged: if (status === Loader.Error) win.avisa("No se pudo abrir la página", true)
                SequentialAnimation { id: fuera; Curva { target: h; property: "opacity"; to: 0; dura: 120 * Tema.lento } ScriptAction { script: if (win.pag !== h.item && !h.nueva) h.source = "" } } }
            Hueco { id: a } Hueco { id: b } } }
    MouseArea { anchors.fill: parent; z: 70; acceptedButtons: Qt.BackButton; onClicked: win.atras() }
    Elige { id: elige } Dialogo { id: dialogo } Aviso { id: aviso }
}
