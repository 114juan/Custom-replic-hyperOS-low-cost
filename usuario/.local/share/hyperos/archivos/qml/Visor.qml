// Fotos: ver una imagen y pasar por las de su carpeta
import QtQuick
import QtQuick.Window
import Hyper
import "."
Window { id: win
    property string inicio; property string carpeta; property var fotos: []; property int cur: 0; readonly property var d: cur >= 0 && cur < fotos.length ? fotos[cur] : null; property bool fav: false
    width: Motor.ajuste("fotosAncho", 1120); height: Motor.ajuste("fotosAlto", 700); minimumWidth: 480; minimumHeight: 360; color: "black"; title: d ? d.nombre + " — Fotos" : "Fotos"
    onClosing: if (visibility === Window.Windowed) { Motor.guarda("fotosAncho", width); Motor.guarda("fotosAlto", height) }
    Component.onCompleted: { const r = Motor.fotos(inicio); carpeta = r.carpeta; fotos = r.lista; cur = r.i; pos = tira = cur; mira() }
    onDChanged: Qt.callLater(mira)
    function mira() { fav = d !== null && Motor.esFavorito(d.ruta); const l = d !== null && /\.(webp|avif|hei[cf]|tiff?|jxl|raw|dng|cr2|nef)$/i.test(d.ruta); medidas = d && !l ? Motor.medidas(d.ruta) : ""; if (l) mide.restart(); else mide.stop() }
    Timer { id: mide; interval: 480; onTriggered: if (win.d) win.medidas = Motor.medidas(win.d.ruta) }   // estos tardan: se miden cuando la foto ya ha llegado
    property string medidas
    // si la carpeta cambia se relee sin mover lo que se esta viendo
    function relee() { const r = Motor.fotos(d ? d.ruta : carpeta + "/."); if (!r.lista.length) { win.close(); return } if (r.lista.length === fotos.length && r.lista.every((x, i) => x.mini === fotos[i].mini)) return; let i = r.i; if (i < 0) i = Math.min(cur, r.lista.length - 1); ir.stop(); at.stop(); fan = null; fotos = r.lista; cur = i; pos = tira = i }
    Connections { target: Motor; function onArchivosCambiados() { if (!yendo.running) win.relee() } function onAviso(t, ic, des) { if (win.active) aviso.muestra(t, ic, des) } }
    // ---- carrusel: pos es la foto que esta en el centro; en un salto largo la que se va ocupa el sitio de la vecina
    property real pos: 0; property real tira: 0; property var fan: null
    Curva { id: ir; target: win; property: "pos"; dura: 420; onFinished: win.fan = null } Curva { id: at; target: win; property: "tira"; dura: 420 }
    function ve(i) { i = Math.max(0, Math.min(fotos.length - 1, i)); if (i === cur) { ir.to = at.to = i; ir.restart(); at.restart(); return } const s = Math.sign(i - cur), v = foto(); if (v) v.lleva(v.ox, v.oy); fan = Math.abs(i - pos) > 1.6 ? { i: i - s, d: d } : null; if (fan) pos = i - s; cur = i; ir.to = at.to = i; ir.restart(); at.restart() }
    property var vista: null; function foto() { return vista }
    function borra() { if (!d || yendo.running) return; const v = foto(); if (v) yendo.start() }
    SequentialAnimation { id: yendo; NumberAnimation { target: zona; property: "cae"; from: 0; to: 1; duration: 190; easing.type: Easing.InQuad } ScriptAction { script: { const r = win.d.ruta, n = win.cur, l = win.fotos.filter((x, i) => i !== n); Motor.papelera([r]); if (!l.length) { win.close(); return } const ult = n >= l.length, i = ult ? l.length - 1 : n; win.fan = { i: ult ? i + 1 : i - 1, d: null }; win.fotos = l; win.cur = i; win.tira = win.pos = ult ? i + 1 : i - 1; zona.cae = 0; ir.to = at.to = i; ir.restart(); at.restart() } } }
    // ---- barras: un toque las quita y la foto ocupa todo
    property real amp: vista && vista.ampliada ? 1 : 0; Behavior on amp { Curva { dura: 260 } } property bool barras: true; property real k: barras ? 1 : 0; Behavior on k { Curva { dura: 340 } } readonly property bool plena: visibility === Window.FullScreen
    function pantalla() { if (plena) { showNormal(); barras = true } else { showFullScreen(); barras = false } }
    Timer { id: solas; interval: 2600; onTriggered: if (win.plena && !menu.abierto && !mb.containsMouse) win.barras = false }
    function atras() { const v = foto(); if (v && v.ampliada) v.amplia(1, win.width / 2, win.height / 2); else if (plena) pantalla(); else win.close() }
    function mas(x, y) { const r = d.ruta, l = [{ t: "Mostrar en su carpeta", icono: "folder_open", f: () => Motor.muestra(r) }, { t: "Copiar", icono: "content_copy", tecla: "Ctrl+C", f: () => win.copia() }, { t: "Copiar ruta", icono: "link", f: () => Motor.copiarTexto(r) }, { sep: true }]
        for (const a of Motor.apps(r, false)) if (!a.id.startsWith("hyper-")) l.push({ t: "Abrir con " + a.nombre, icono: "open_in_new", f: () => Motor.abrirCon(a.id, [r], false) }); menu.abre(x, y, l, false) }
    function copia() { Motor.copiar([d.ruta], false); aviso.muestra("Foto copiada", "content_copy", false) }
    Item { id: raiz; anchors.fill: parent; focus: true
        Keys.onPressed: e => { const t = e.key, v = win.vista; e.accepted = true; if (!win.d) return
            if (t === Qt.Key_Right || t === Qt.Key_Down || t === Qt.Key_PageDown || t === Qt.Key_Space) win.ve(win.cur + 1); else if (t === Qt.Key_Left || t === Qt.Key_Up || t === Qt.Key_PageUp || t === Qt.Key_Backspace) win.ve(win.cur - 1)
            else if (t === Qt.Key_Home) win.ve(0); else if (t === Qt.Key_End) win.ve(win.fotos.length - 1); else if (t === Qt.Key_Delete) win.borra(); else if (t === Qt.Key_Escape) win.atras()
            else if (t === Qt.Key_F11 || t === Qt.Key_F || t === Qt.Key_Return || t === Qt.Key_Enter) win.pantalla(); else if (t === Qt.Key_R && v) v.giro += e.modifiers & Qt.ShiftModifier ? -90 : 90
            else if ((t === Qt.Key_Plus || t === Qt.Key_Equal) && v) v.amplia(v.meta * 1.5, win.width / 2, win.height / 2); else if (t === Qt.Key_Minus && v) v.amplia(v.meta / 1.5, win.width / 2, win.height / 2); else if (t === Qt.Key_0 && v) v.amplia(1, win.width / 2, win.height / 2)
            else if (t === Qt.Key_C && e.modifiers & Qt.ControlModifier) win.copia(); else if (t === Qt.Key_Z && e.modifiers & Qt.ControlModifier) Motor.deshacer(); else if ((t === Qt.Key_W || t === Qt.Key_Q) && e.modifiers & Qt.ControlModifier) win.close(); else e.accepted = false }
        Item { id: zona; anchors.fill: parent; property real cae: 0; opacity: 1 - cae; scale: 1 - .1 * cae
            Repeater { id: rep; model: 5; Item { id: c; required property int index; property alias f: laf
                readonly property int i: { const b = win.cur - 2; return b + ((index - b) % 5 + 5) % 5 } readonly property var dd: win.fan && win.fan.i === i ? win.fan.d : i >= 0 && i < win.fotos.length && Math.abs(i - win.cur) < 2 ? win.fotos[i] : null
                x: Math.round((i - win.pos) * (win.width + 28)); width: win.width; height: win.height; visible: dd !== null && Math.abs(i - win.pos) < 1
                Foto { id: laf; anchors.fill: parent; d: c.dd; actual: c.i === win.cur; onActualChanged: if (actual) win.vista = laf; Component.onCompleted: if (actual) win.vista = laf; arriba: 56 * win.k; abajo: 136 * win.k } } } }
        MouseArea { id: mo; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton; property real px; property real py; property real qx; property real qy; property real p0; property int que: 0; property real vx: 0; property real ux; property real ut
            cursorShape: win.plena && !win.barras && !solas.running ? Qt.BlankCursor : que === 2 ? Qt.ClosedHandCursor : Qt.ArrowCursor
            onPressed: e => { menu.cierra(); if (e.button === Qt.BackButton) { win.ve(win.cur - 1); return } if (e.button === Qt.ForwardButton) { win.ve(win.cur + 1); return } if (e.button === Qt.RightButton) { if (win.d) win.mas(e.x, e.y); return } const v = win.vista; que = 0; px = e.x; py = e.y; qx = v ? v.ox : 0; qy = v ? v.oy : 0; p0 = win.pos; ux = e.x; ut = Date.now(); vx = 0 }
            onPositionChanged: e => { if (win.plena) { win.barras = true; solas.restart() } if (!(pressedButtons & Qt.LeftButton)) return; const dx = e.x - px, dy = e.y - py, v = win.vista; if (!v) return
                if (!que) { if (Math.abs(dx) + Math.abs(dy) < 7) return; que = v.ampliada ? 2 : 1; un.stop(); if (que === 1) { ir.stop(); at.stop(); p0 = win.pos; px = e.x } }
                if (que === 2) v.lleva(qx + dx, qy + dy); else { const n = Date.now(); if (n > ut) { vx = .6 * vx + .4 * (e.x - ux) / (n - ut); ux = e.x; ut = n } let p = p0 - (e.x - px) / win.width; const u = win.fotos.length - 1; if (p < 0) p *= .3; else if (p > u) p = u + (p - u) * .3; win.pos = win.tira = Math.max(win.cur - 1, Math.min(win.cur + 1, p)) } }
            onReleased: e => { if (e.button !== Qt.LeftButton) return; if (que === 1) { const m = win.pos - win.cur; win.ve(win.cur + (vx < -.35 && m > 0 || m > .3 ? 1 : vx > .35 && m < 0 || m < -.3 ? -1 : 0)) } else if (que === 0) un.restart(); que = 0 }
            onDoubleClicked: e => { un.stop(); que = 3; const v = win.vista; if (v && e.button === Qt.LeftButton) v.amplia(v.ampliada ? 1 : Math.max(2, Math.min(v.tope, 1 / v.cabe)), e.x, e.y) }
            onWheel: w => { const v = win.vista; if (v) v.amplia(v.meta * Math.pow(1.0022, w.angleDelta.y), w.x, w.y) }
            Timer { id: un; interval: 230; onTriggered: { win.barras = !win.barras; solas.stop() } } }
        // ---- arriba
        Rectangle { width: parent.width; height: 110; opacity: win.k * win.amp; visible: opacity > .01; gradient: Gradient { GradientStop { position: 0; color: "#b0000000" } GradientStop { position: 1; color: "transparent" } } }
        Item { width: parent.width; height: 56; opacity: win.k; visible: win.k > .01; transform: Translate { y: -20 * (1 - win.k) }
            Column { anchors.centerIn: parent; spacing: 1; Text { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, win.width - 220); text: win.d ? win.d.nombre : ""; elide: Text.ElideMiddle; color: Tema.texto; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 16; weight: Font.Medium } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.d ? win.d.fecha + (win.medidas ? "   |   " + win.medidas : "") + "   |   " + win.d.tam : ""; color: Qt.tint(Tema.tenue, Qt.rgba(.86, .86, .87, win.amp)); textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 12 } } }
            Row { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } Boton { icono: win.plena ? "fullscreen_exit" : "fullscreen"; ayuda: win.plena ? "Salir" : "Pantalla completa"; onToca: win.pantalla() } } }
        // ---- abajo: tira de la carpeta y acciones
        Item { id: ab; width: parent.width; height: 136; y: parent.height - height * win.k; opacity: win.k; visible: win.k > .01; MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; onWheel: w => { at.to = Math.max(0, Math.min(win.fotos.length - 1, (at.running ? at.to : win.tira) - w.angleDelta.y / 40)); at.restart() } }
            Rectangle { y: -54; width: parent.width; height: parent.height + 54; opacity: win.amp; visible: win.amp > .01; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: .45; color: "#98000000" } GradientStop { position: 1; color: "#d8000000" } } }
            ListView { id: li; width: parent.width; height: 52; y: 8; orientation: ListView.Horizontal; interactive: false; model: win.fotos.length; cacheBuffer: 200; leftMargin: width / 2; rightMargin: width / 2; function centra() { contentX = originX + win.tira * 54 + 27 - width / 2 }
                onOriginXChanged: Qt.callLater(centra); onLeftMarginChanged: Qt.callLater(centra); onWidthChanged: centra(); onCountChanged: Qt.callLater(centra); Component.onCompleted: Qt.callLater(centra); Connections { target: win; function onTiraChanged() { li.centra() } }
                delegate: Item { id: t; required property int index; width: 54; height: 52; readonly property bool es: index === win.cur
                    Image { anchors.centerIn: parent; width: 48; height: 48; asynchronous: true; sourceSize: Qt.size(48, 48); source: win.fotos[t.index] ? "image://mini/" + win.fotos[t.index].mini : ""; property real n: t.es ? 1 : 0; Behavior on n { Curva { dura: 340 } } scale: mt.pressed ? .84 : .84 + .16 * n; opacity: status === Image.Ready ? .5 + .5 * Math.max(n, mt.containsMouse ? .6 : 0) : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
                    MouseArea { id: mt; anchors.fill: parent; hoverEnabled: true; onClicked: win.ve(t.index) } } }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 70; width: fb.width + 28; height: 52; radius: 26; color: "#1f1f21"; border { width: 1; color: "#2c2c2e" }
                Row { id: fb; anchors.centerIn: parent; spacing: 10
                    Boton { sube: true; icono: "rotate_right"; ayuda: "Girar (R)"; onToca: { const v = win.vista; if (v) v.giro += 90 } }
                    Boton { sube: true; icono: "favorite"; lleno: win.fav; tinte: win.fav ? Tema.rojo : Tema.texto; ayuda: win.fav ? "Quitar de Favoritos" : "Favorito"; onToca: { Motor.favorito(win.d.ruta); win.fav = Motor.esFavorito(win.d.ruta) } }
                    Boton { sube: true; icono: "delete"; ayuda: "Eliminar (Supr)"; onToca: win.borra() }
                    Boton { sube: true; icono: "more_horiz"; ayuda: "Más"; onToca: { const p = mapToItem(null, width / 2, 0); win.mas(p.x, p.y - 6) } } } } } }
    Rectangle { id: aviso; property bool ver: false; property bool des: false; property real k: ver ? 1 : 0; Behavior on k { Curva { dura: 340 } } z: 65; visible: k > .01; opacity: k; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - (58 + 136 * win.k) + 20 * (1 - k); width: fa.width + 40; height: 48; radius: 20; color: "#1c1b1d"; border { width: 1; color: "#303033" }
        function muestra(t, ic, x) { ta.text = t; si.text = ic; des = x; ver = true; fin.interval = x ? 5000 : 2200; fin.restart() } Timer { id: fin; onTriggered: aviso.ver = false }
        Row { id: fa; anchors.centerIn: parent; spacing: 12; Simbolo { id: si; anchors.verticalCenter: parent.verticalCenter; tam: 21; lleno: true; color: text === "error" ? "#ff6b63" : Tema.ambar } Text { id: ta; anchors.verticalCenter: parent.verticalCenter; color: "#c4c4c6"; textFormat: Text.PlainText; elide: Text.ElideMiddle; width: Math.min(implicitWidth, win.width - 240); font { family: Tema.letra; pixelSize: 14 } } Pastilla { visible: aviso.des; anchors.verticalCenter: parent.verticalCenter; height: 32; texto: "Deshacer"; llena: true; on: true; fondoOn: Tema.azul; onToca: { aviso.ver = false; Motor.deshacer() } } } }
    Menu { id: menu; onCerrado: raiz.forceActiveFocus() }
}
