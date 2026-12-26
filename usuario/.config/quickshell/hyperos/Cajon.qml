import Quickshell
import Quickshell.Io
import QtQuick
import "Indice.js" as I   // el indice de la app Ajustes (copia de ajustes/qml/Indice.js)
Item {
    id: v
    property bool activa: false; property bool vivo: false
    signal fuera(); signal lanza2(string icono, real x, real y); signal ajuste(string ruta, real x, real y); signal copia(string texto); signal web(string texto); signal ejecuta(string texto); property bool ordenes: false; onActivaChanged: if (!activa) ordenes = false   // ordenes: abierto con Win+R
    property var globos: ({})
    anchors.fill: parent; visible: activa
    property int lado: 1; readonly property real des: cambio.val; Resorte { id: cambio; z: 1; entra: .34; sale: .34; fin: .002 }   // al cambiar de categoria, la rejilla entra desde ese lado
    function pon(i) { if (i === cat && !filtro) return; lado = i >= cat ? 1 : -1; busca.text = ""; cat = i; rejilla.currentIndex = 0; rejilla.positionViewAtBeginning(); cambio.va(1, 0) }
    function abre() { flechas = false; busca.text = ""; cambio.salta(0); cat = 0; rejilla.currentIndex = 0; rejilla.positionViewAtBeginning(); busca.forceActiveFocus() }
    readonly property real k: hoj.val; Resorte { id: hoj; meta: v.vivo ? 1 : 0; entra: .5; sale: .36; fin: .0005 }
    component Fila: Resorte { property int n: 0; meta: v.vivo ? 1 : 0; retraso: 120 + Tema.turno(n); entra: .46; sale: .3; retrasoSale: 60 }
    property list<Resorte> filas: [Fila { n: 0 }, Fila { n: 1 }, Fila { n: 2 }, Fila { n: 3 }, Fila { n: 4 }, Fila { n: 5 }, Fila { n: 6 }]
    property bool flechas: false; property string filtro: ""; property int cat: 0
    readonly property var cats: [["Todas", []], ["Internet", ["Network"]], ["Multimedia", ["AudioVideo", "Audio", "Video", "Graphics"]], ["Oficina", ["Office"]], ["Desarrollo", ["Development"]], ["Utilidades", ["Utility"]], ["Sistema", ["System"]], ["Ajustes", ["Settings"]]]
    // duplicados y utilidades internas que solo hacen ruido (siguen instaladas)
    readonly property var ocultas: ["xfce4-about", "xfce4-file-manager", "xfce4-web-browser", "xfce4-mail-reader", "xfce4-terminal-emulator", "xfce4-appfinder", "xfce4-run", "xfce4-session-logout", "thunar-bulk-rename", "thunar-settings", "rofi", "rofi-theme-selector", "qv4l2", "qvidcap", "reflector-simple", "yad-icon-browser", "yad-settings", "xfce4-clipman", "uxterm", "xterm", "bssh", "bvnc", "avahi-discover", "picom", "org.quickshell", "stoken-gui", "stoken-gui-small", "lstopo", "electron"]
    readonly property var todas: DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name && !ocultas.includes(a.id)).sort((a, b) => a.name.localeCompare(b.name))
    // como se llaman en Windows
    readonly property var otros: ({ "xfce4-terminal": "cmd powershell consola simbolo del sistema wt", "org.xfce.mousepad": "notepad bloc de notas wordpad", "galculator": "calc calculadora", "hyper-archivos": "explorer explorador de archivos este equipo", "xfce4-taskmanager": "taskmgr administrador de tareas",
        "hyper-ajustes": "control panel de control configuracion settings", "google-chrome": "navegador edge", "org.xfce.ristretto": "fotos imagenes", "xfce4-screenshooter": "snippingtool recortes", "org.xfce.Parole": "reproductor de windows media wmplayer peliculas", "org.pulseaudio.pavucontrol": "sndvol mezclador de volumen" })
    function apodo(a, f) { const o = otros[a.id]; return f.length > 2 && !!o && (" " + o).includes(" " + f) }
    readonly property var lista: {
        const f = llano(filtro.trim())
        if (f && ordenes) return todas.filter(a => llano(a.name).startsWith(f) || apodo(a, f))
        if (f) { const n = a => a.categories.includes("Settings") && a.id !== "hyper-ajustes" ? 0 : llano(a.name).split(/[\s-]+/).some(p => p.startsWith(f)) || apodo(a, f) ? 2 : llano(a.name).includes(f) ? 1 : 0, as = todas.filter(a => llano(a.name + " " + a.genericName + " " + a.keywords.join(" ")).includes(f) || apodo(a, f)).sort((a, b) => n(b) - n(a))
            const aj = f.length < 2 ? [] : hallaAjustes(f), i = as.findIndex(a => n(a) < 2), k = i < 0 ? as.length : i; return as.slice(0, k).concat(aj, as.slice(k)) }   // primero las apps que se llaman asi, luego los ajustes y al final el resto
        if (cat === 0) return todas.filter(a => a.id !== "thunar" && !(a.categories.includes("Settings") && a.id !== "hyper-ajustes"))   // Archivos ya hace de gestor; Thunar sigue en Sistema y en el buscador
        return todas.filter(a => cats[cat][1].some(c => a.categories.includes(c)))
    }
    function busca0() { if (!ordenes) { web(filtro.trim()); return } if (existe.running) return; existe.que = filtro.trim(); existe.running = true }
    property bool mal: false; onFiltroChanged: mal = false
    Process { id: existe; property string que: ""; command: ["sh", "-c", "case $1 in *.*/*|*://*|www.*) exit 0;; esac; p=${1%% *}; case $p in ~*) p=$HOME${p#?};; esac; command -v \"$p\" >/dev/null || [ -e \"$p\" ] || [ -e \"$1\" ] || case $p in *.??|*.???) exit 0;; *) exit 1;; esac", "_", que]
        onExited: c => { if (c === 0) v.ejecuta(que); else { v.mal = true; sacude.restart() } } }
    property real golpe: 0; SequentialAnimation { id: sacude   // «eso no»: tres vaivenes que se apagan
        NumberAnimation { target: v; property: "golpe"; to: 9; duration: 60; easing.type: Easing.OutQuad } NumberAnimation { target: v; property: "golpe"; to: -7; duration: 90; easing.type: Easing.InOutQuad }
        NumberAnimation { target: v; property: "golpe"; to: 4; duration: 80; easing.type: Easing.InOutQuad } NumberAnimation { target: v; property: "golpe"; to: 0; duration: 90; easing.type: Easing.OutQuad } }
    readonly property bool nada: filtro.trim() !== "" && !cuenta && lista.length === 0
    // cuentas escritas en el buscador: 12*3,5  (80+20)/4  2^10  15% de 80
    readonly property string cuenta: calcula(filtro)
    function calcula(s) {
        s = s.replace(/\s+/g, "").replace(/%de/gi, "%*").replace(/[x×]/gi, "*").replace(/[÷:]/g, "/").replace(/=$/, ""); if (!/^[-+*\/^()%.,\d]+$/.test(s) || !/\d/.test(s) || !/[-+*\/^%]/.test(s.slice(1))) return ""
        s = s.replace(/,/g, "."); let i = 0, num, pot, prod, suma
        num = () => { if (s[i] === "-") { i++; return -pot() } if (s[i] === "+") { i++; return pot() } if (s[i] === "(") { i++; const r = suma(); if (s[i++] !== ")") throw 0; return r } const m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i)); if (!m) throw 0; i += m[0].length; return parseFloat(m[0]) }
        pot = () => { let b = num(); while (s[i] === "%") { i++; b /= 100 } if (s[i] === "^") { i++; return Math.pow(b, pot()) } return b }
        prod = () => { let r = pot(); while (s[i] === "*" || s[i] === "/") { const o = s[i++], q = pot(); r = o === "*" ? r * q : r / q } return r }
        suma = () => { let r = prod(); while (s[i] === "+" || s[i] === "-") { const o = s[i++], q = prod(); r = o === "+" ? r + q : r - q } return r }
        try { const r = suma(); if (i < s.length || !isFinite(r)) return ""; return String(parseFloat(r.toPrecision(12))).replace(".", ",") } catch (x) { return "" }
    }
    function llano(s) { return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    function hallaAjustes(f) { return I.busca(f, llano).filter(c => c.n < 5).slice(0, 6).map(c => { const s = I.sec[c.ruta.split("/")[0]]; return { ajuste: c.ruta + (c.clave ? ":" + c.clave : ""), name: c.t, glifo: s.g, tinte: s.c } }) }
    readonly property var frecuentes: { const u = uso.apps; return todas.filter(a => u[a.id]).sort((a, b) => u[b.id] - u[a.id]).slice(0, 6) }
    function lanza(a, it) { if (!a) return; if (a.ajuste) { const q = it ? it.mapToItem(v, it.width / 2, 40) : { x: width / 2, y: height / 2 }; v.ajuste(a.ajuste, q.x, q.y); return } const u = Object.assign({}, uso.apps); u[a.id] = (u[a.id] || 0) + 1; uso.apps = u; archivo.writeAdapter(); const p = it ? it.mapToItem(v, it.width / 2, 40) : { x: width / 2, y: height / 2 }; v.lanza2(a.icon, p.x, p.y); Lanza.app(a) }
    FileView { id: archivo; path: Quickshell.env("HOME") + "/.local/state/hyperos/uso.json"; blockLoading: true; printErrors: false; JsonAdapter { id: uso; property var apps: ({}) } }
    MouseArea { anchors.fill: parent; onClicked: v.fuera() }
    Item { id: hoja; width: v.width; height: v.height; y: v.height * (1 - v.k)
    Rectangle { width: parent.width; height: parent.height + 60; radius: 44 * Math.min(1, 4 * (1 - v.k)); color: Tema.fondo }
    component Icono: Item {
        id: ic; property var app; property int orden: -1
        readonly property real k: orden < 0 || orden > 41 ? 1 : v.filas[Math.floor(orden / 6)].val
        opacity: k; transform: Translate { y: -14 * (1 - ic.k) }
         property bool marcado: false; width: rejilla.cellWidth; height: rejilla.cellHeight
        Column {
            anchors.centerIn: parent; spacing: 7
            Dibujo { anchors.horizontalCenter: parent.horizontalCenter; width: 60; height: 60; lado: 60
                nombre: ic.app && !ic.app.ajuste ? ic.app.icon : "org.xfce.settings.manager"
                Rectangle { visible: !!ic.app && !!ic.app.ajuste; anchors { fill: parent; margins: 3 } radius: 15; color: visible ? ic.app.tinte : "#000"; Simbolo { anchors.centerIn: parent; text: parent.visible ? ic.app.glifo : ""; tam: 32; color: "white" } }
                Resorte { id: tp; meta: toca.pressed ? .92 : 1; z: .99; entra: .3; sale: .15 } scale: tp.val; layer { enabled: tp.val !== 1; smooth: true }
                Globo { n: ic.app && !ic.app.ajuste ? v.globos[ic.app.id] || 0 : 0; tam: 21; anchors { right: parent.right; top: parent.top; margins: -5 } } }
            Text { width: 130; text: ic.app ? ic.app.name : ""; color: Tema.texto; font { family: Tema.letra; pixelSize: 13 } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
        }
        Rectangle { z: -1; anchors.centerIn: parent; width: 140; height: parent.height - 6; radius: 20; color: "#ffffff"; opacity: ic.marcado ? .09 : toca.containsMouse ? .05 : 0; scale: ic.marcado ? 1 : .92; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on scale { Curva { duration: 400 } } }
        MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; onClicked: v.lanza(ic.app, ic) }
    }
    Row {
        id: pesta; anchors { top: parent.top; topMargin: 38; left: rejilla.left; leftMargin: 34 } spacing: 24
        Repeater { id: rep; model: v.cats
            Item { required property var modelData; required property int index; width: t.width; height: 34
                Text { id: t; text: parent.modelData[0]; color: v.cat === parent.index && !v.filtro ? Tema.azul : mp.containsMouse ? Tema.texto : "#b8b8ba"; Behavior on color { ColorAnimation { duration: 200 } } font { family: Tema.letra; pixelSize: 18 } }
                MouseArea { id: mp; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: v.pon(parent.index) } } }
    }
    // una sola raya que se desliza de una categoria a otra
    Rectangle { id: raya; readonly property Item pes: rep.count > v.cat ? rep.itemAt(v.cat) : null; Resorte { id: rx; meta: raya.pes ? raya.pes.x + raya.pes.width / 2 : 0; vale: v.vivo && hoj.val > .5; z: .95; entra: .34; fin: .05 }
        x: pesta.x + rx.val - width / 2; y: pesta.y + 31; width: 26; height: 3; radius: 2; color: Tema.azul; opacity: v.filtro ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 160 } } }
    GridView {
        id: rejilla; opacity: 1 - v.des; transform: Translate { x: 46 * v.lado * v.des }
        anchors { top: pesta.bottom; topMargin: 10; bottom: caja.top; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
        width: 960; cellWidth: 160; cellHeight: 116; clip: true; cacheBuffer: 900; readonly property bool fila0: v.cat === 0 && !v.filtro && v.frecuentes.length > 0; flickDeceleration: 2600; maximumFlickVelocity: 5000; boundsBehavior: Flickable.DragOverBounds
        model: v.lista; delegate: Icono { required property var modelData; required property int index; app: modelData; orden: index + (rejilla.fila0 ? 6 : 0); marcado: (v.filtro !== "" || v.flechas) && index === rejilla.currentIndex }
        header: Item { width: 960; height: visible ? 134 : 0; visible: v.cat === 0 && !v.filtro && v.frecuentes.length > 0
            Row { Repeater { model: v.frecuentes; Icono { required property var modelData; required property int index; app: modelData; orden: index } } }
            Rectangle { anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter } width: 920; height: 1; color: Tema.borde } }
    }
    // nada con ese nombre: ofrece buscarlo en el navegador (solo si se pide)
    Column { Resorte { id: na; meta: v.nada ? 1 : 0; retraso: 160; entra: .34; sale: .22 }
        visible: na.val > .01; opacity: na.val; anchors { horizontalCenter: parent.horizontalCenter; top: pesta.bottom; topMargin: 120 + 14 * (1 - na.val) } spacing: 16
        Text { anchors.horizontalCenter: parent.horizontalCenter; visible: !v.ordenes; text: "No hay apps ni ajustes con ese nombre"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 16 } }
        Rectangle { id: bw; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(460, tw.implicitWidth + 72); height: 44; radius: 22; color: mw.containsMouse ? "#38383b" : "#2c2c2e"; Behavior on color { ColorAnimation { duration: 150 } } Hunde { id: hw; zona: mw; a: .95 } scale: hw.val; layer { enabled: hw.val !== 1; smooth: true }
            Simbolo { anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter } text: v.mal ? "error" : v.ordenes ? "terminal" : "public"; tam: 20; color: v.mal ? Tema.rojo : Tema.azul }
            Text { id: tw; anchors { left: parent.left; leftMargin: 48; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: v.mal ? "No se encuentra «" + v.filtro.trim().split(" ")[0] + "»" : v.ordenes ? "Ejecutar «" + v.filtro.trim() + "»" : "Buscar en la web"; color: Tema.texto; elide: Text.ElideRight; font { family: Tema.letra; pixelSize: 15; weight: 500 } }
            MouseArea { id: mw; anchors.fill: parent; hoverEnabled: true; onClicked: v.busca0() } } }
    // resultado de la cuenta: Intro o clic lo copia
    Column { id: resul; property string ultimo: ""; Connections { target: v; function onCuentaChanged() { if (v.cuenta) resul.ultimo = v.cuenta } }
        Resorte { id: ap; meta: v.cuenta ? 1 : 0; entra: .34; sale: .22 }
        visible: ap.val > .01; opacity: ap.val; anchors { horizontalCenter: parent.horizontalCenter; top: pesta.bottom; topMargin: 120 + 14 * (1 - ap.val) } spacing: 10
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: resul.ultimo; color: mr.containsMouse ? Tema.azul : Tema.texto; font { family: Tema.letra; pixelSize: 68; weight: 300 } Behavior on color { ColorAnimation { duration: 150 } }
            MouseArea { id: mr; anchors.fill: parent; hoverEnabled: true; onClicked: v.copia(resul.ultimo) } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Intro para copiar"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } } }
    Rectangle {
        id: caja; anchors { bottom: parent.bottom; bottomMargin: 26; horizontalCenter: parent.horizontalCenter } transform: Translate { x: v.golpe } width: 540; height: 50; radius: 25; color: "#1e1e1e"; border.color: v.mal ? Tema.rojo : busca.text ? Tema.azul : Tema.borde; Behavior on border.color { ColorAnimation { duration: 160 } }
        Simbolo { anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter } text: v.ordenes ? "terminal" : "search"; color: Tema.tenue; tam: 21 }
        TextInput { id: busca; anchors { fill: parent; leftMargin: 50; rightMargin: 20 } verticalAlignment: TextInput.AlignVCenter; color: Tema.texto; cursorDelegate: Cursor {} font { family: Tema.letra; pixelSize: 16 } clip: true; focus: true
            onTextChanged: { v.filtro = text; rejilla.currentIndex = 0 }
            Keys.onPressed: e => {
                const n = v.lista.length; let i = rejilla.currentIndex
                if (e.key === Qt.Key_Escape) { if (text) text = ""; else v.fuera() }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (v.cuenta) v.copia(v.cuenta); else if (v.nada) v.busca0(); else if (v.filtro || v.flechas) v.lanza(v.lista[Math.max(0, i)], rejilla.itemAtIndex(Math.max(0, i))) }
                else if (!v.flechas && !v.filtro && [Qt.Key_Down, Qt.Key_Up, Qt.Key_Right, Qt.Key_Left].includes(e.key)) { v.flechas = true; i = 0 }
                else if (e.key === Qt.Key_Down) i += 6; else if (e.key === Qt.Key_Up) i -= 6
                else if (e.key === Qt.Key_Right) i++; else if (e.key === Qt.Key_Left) i--
                else if (e.key === Qt.Key_Tab) { v.pon((v.cat + 1) % v.cats.length); i = 0 }
                else return
                rejilla.currentIndex = Math.max(0, Math.min(n - 1, i)); e.accepted = true } }
        Text { visible: !busca.text; anchors { left: parent.left; leftMargin: 53; verticalCenter: parent.verticalCenter } text: v.ordenes ? "Escribe una aplicación, una orden, una carpeta o una web" : "Buscar aplicaciones y ajustes"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 16 } }
    }
    }
}
